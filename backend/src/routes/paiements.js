/**
 * Routes Paiements — /api/paiements
 * Gère : initiation MTN MoMo, Orange Money, webhooks, vérification statut
 */

const express = require('express');
const mongoose = require('mongoose');
const router = express.Router();

const mtnService = require('../services/mtnMomoService');
const orangeService = require('../services/orangeMoneyService');
const fcm = require('../services/firebaseService');
const { authMiddleware } = require('../middleware/auth');

// ──────────────────────────────────────────────────────
// POST /api/paiements/initier
// Déclenche le paiement Mobile Money selon le mode choisi
// ──────────────────────────────────────────────────────
router.post('/initier', authMiddleware, async (req, res, next) => {
  try {
    const { commandeId, modePaiement } = req.body;

    const Commande = mongoose.model('Commande');
    const commande = await Commande.findOne({
      _id: commandeId,
      client: req.user._id,
      statutPaiement: 'en_attente',
    }).populate('produit client');

    if (!commande) {
      return res.status(404).json({ message: 'Commande introuvable ou déjà payée' });
    }

    let result = {};

    if (modePaiement === 'mtn_momo') {
      // ── MTN MoMo ──────────────────────────────────────
      const referenceId = await mtnService.initierPaiement({
        telephone: req.user.telephone,
        montant: commande.montantTotal,
        commandeId: commande._id.toString(),
        description: `GazExpress — ${commande.produit.nom} x${commande.quantite}`,
      });

      // Stocker la référence en base pour le webhook
      commande.referenceTransaction = referenceId;
      commande.modePaiement = 'mtn_momo';
      await commande.save();

      result = {
        methode: 'mtn_momo',
        referenceId,
        message: 'Approbation MTN MoMo envoyée sur votre téléphone. Confirmez dans l\'app.',
      };
    } else if (modePaiement === 'orange_money') {
      // ── Orange Money ──────────────────────────────────
      const { paymentUrl, notifToken, payToken } = await orangeService.initierPaiement({
        commandeId: commande._id.toString(),
        montant: commande.montantTotal,
        description: `GazExpress — ${commande.produit.nom}`,
      });

      // Stocker les tokens Orange pour validation webhook
      commande.referenceTransaction = payToken;
      commande.orangeNotifToken = notifToken; // champ ajouté dynamiquement
      commande.modePaiement = 'orange_money';
      await commande.save();

      result = {
        methode: 'orange_money',
        paymentUrl,   // URL à ouvrir dans la WebView Flutter
        payToken,
        message: 'Redirigez l\'utilisateur sur l\'URL de paiement Orange.',
      };
    } else if (modePaiement === 'cash') {
      commande.modePaiement = 'cash';
      commande.statutPaiement = 'en_attente'; // payé à la livraison
      await commande.save();
      result = { methode: 'cash', message: 'Paiement cash à la livraison.' };
    } else {
      return res.status(400).json({ message: 'Mode de paiement invalide' });
    }

    res.json({ success: true, ...result });
  } catch (err) {
    next(err);
  }
});

// ──────────────────────────────────────────────────────
// GET /api/paiements/statut/:commandeId
// Vérification manuelle du statut (polling Flutter si pas de webhook)
// ──────────────────────────────────────────────────────
router.get('/statut/:commandeId', authMiddleware, async (req, res, next) => {
  try {
    const Commande = mongoose.model('Commande');
    const commande = await Commande.findOne({
      _id: req.params.commandeId,
      client: req.user._id,
    }).populate('client', 'fcmToken telephone');

    if (!commande) return res.status(404).json({ message: 'Commande introuvable' });

    let statutDistant = null;

    if (commande.modePaiement === 'mtn_momo' && commande.referenceTransaction) {
      const { statut } = await mtnService.verifierStatut(commande.referenceTransaction);
      statutDistant = statut;

      if (statut === 'SUCCESSFUL' && commande.statutPaiement !== 'paye') {
        await _confirmerPaiement(commande, 'MTN MoMo');
      } else if (statut === 'FAILED') {
        commande.statutPaiement = 'echoue';
        await commande.save();
      }
    } else if (commande.modePaiement === 'orange_money' && commande.referenceTransaction) {
      const { statut } = await orangeService.verifierStatut(commande.referenceTransaction);
      statutDistant = statut;

      if (statut === 'SUCCESS' && commande.statutPaiement !== 'paye') {
        await _confirmerPaiement(commande, 'Orange Money');
      }
    }

    res.json({
      success: true,
      statutPaiement: commande.statutPaiement,
      statutCommande: commande.statut,
      statutDistant,
    });
  } catch (err) {
    next(err);
  }
});

// ──────────────────────────────────────────────────────
// POST /api/paiements/mtn/callback   ← Webhook MTN MoMo
// Appelé automatiquement par MTN après confirmation
// ──────────────────────────────────────────────────────
router.post('/mtn/callback', async (req, res) => {
  try {
    const { externalId, status, financialTransactionId } = req.body;
    console.log('📩 MTN Webhook reçu:', { externalId, status });

    const Commande = mongoose.model('Commande');
    const commande = await Commande.findOne({ referenceTransaction: externalId })
      .populate('client', 'fcmToken telephone nom');

    if (!commande) {
      console.warn('[MTN Webhook] Commande introuvable pour externalId:', externalId);
      return res.sendStatus(200); // Toujours 200 pour éviter retry MTN
    }

    if (status === 'SUCCESSFUL') {
      await _confirmerPaiement(commande, 'MTN MoMo');
    } else if (status === 'FAILED') {
      commande.statutPaiement = 'echoue';
      commande.historique.push({ statut: 'echoue_paiement', message: 'Paiement MTN MoMo échoué' });
      await commande.save();
    }

    res.sendStatus(200);
  } catch (err) {
    console.error('[MTN Webhook] Erreur:', err.message);
    res.sendStatus(200); // Toujours 200 même en cas d'erreur interne
  }
});

// ──────────────────────────────────────────────────────
// POST /api/paiements/orange/callback  ← Webhook Orange Money
// ──────────────────────────────────────────────────────
router.post('/orange/callback', async (req, res) => {
  try {
    const { order_id, status, notif_token, txnid } = req.body;
    console.log('📩 Orange Webhook reçu:', { order_id, status });

    const Commande = mongoose.model('Commande');
    const commande = await Commande.findById(order_id)
      .populate('client', 'fcmToken telephone nom');

    if (!commande) {
      console.warn('[Orange Webhook] Commande introuvable:', order_id);
      return res.sendStatus(200);
    }

    // Valider le notif_token pour sécuriser le webhook
    const tokenValide = orangeService.validerWebhook(notif_token, commande.orangeNotifToken);
    if (!tokenValide) {
      console.warn('[Orange Webhook] Token invalide — webhook ignoré');
      return res.sendStatus(200);
    }

    if (status === 'SUCCESS') {
      await _confirmerPaiement(commande, 'Orange Money');
    } else if (status === 'FAILED' || status === 'CANCELLED') {
      commande.statutPaiement = 'echoue';
      commande.historique.push({ statut: 'echoue_paiement', message: `Paiement Orange Money: ${status}` });
      await commande.save();
    }

    res.sendStatus(200);
  } catch (err) {
    console.error('[Orange Webhook] Erreur:', err.message);
    res.sendStatus(200);
  }
});

// ──────────────────────────────────────────────────────
// Fonction interne : confirmer le paiement et notifier
// ──────────────────────────────────────────────────────
async function _confirmerPaiement(commande, operateur) {
  if (commande.statutPaiement === 'paye') return; // Idempotence

  commande.statutPaiement = 'paye';
  commande.statut = 'confirme';
  commande.historique.push({
    statut: 'confirme',
    message: `Paiement ${operateur} confirmé`,
  });
  await commande.save();

  // Notification push au client
  const fcmToken = commande.client?.fcmToken;
  if (fcmToken) {
    await fcm.notifierPaiementConfirme(fcmToken, {
      commandeId: commande._id.toString(),
      montant: commande.montantTotal,
      operateur,
    });
  }

  console.log(`✅ Paiement ${operateur} confirmé pour commande ${commande._id}`);
}

module.exports = router;
