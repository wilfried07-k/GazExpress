/**
 * Routes Commandes — /api/commandes
 * Intègre : assignation automatique livreur, FCM push, SMS Orange
 */

const express = require('express');
const mongoose = require('mongoose');
const router = express.Router();

const fcm = require('../services/firebaseService');
const sms = require('../services/smsService');

// POST /api/commandes
router.post('/', async (req, res, next) => {
  try {
    const { produitId, quantite, adresseLivraison, modePaiement, pickupStationId } = req.body;

    if (!produitId || typeof produitId !== 'string' || !mongoose.Types.ObjectId.isValid(produitId)) {
      return res.status(400).json({ message: 'Produit invalide' });
    }

    if (!quantite || typeof quantite !== 'number' || quantite < 1) {
      return res.status(400).json({ message: 'Quantité invalide' });
    }

    if (!['mtn_momo', 'orange_money', 'cash'].includes(modePaiement)) {
      return res.status(400).json({ message: 'Mode de paiement invalide' });
    }

    const Produit = mongoose.model('Produit');
    const produit = await Produit.findById(produitId);
    if (!produit || !produit.disponible) {
      return res.status(404).json({ message: 'Produit non disponible' });
    }

    const montantTotal = produit.prix * quantite;
    const Commande = mongoose.model('Commande');

    // If a pickup station is provided, validate and attach it
    let pickupStation = null;
    if (pickupStationId && typeof pickupStationId === 'string') {
      if (!mongoose.Types.ObjectId.isValid(pickupStationId)) {
        return res.status(400).json({ message: 'Station invalide' });
      }
      const Station = mongoose.model('Station');
      pickupStation = await Station.findById(pickupStationId);
      if (!pickupStation) return res.status(404).json({ message: 'Station introuvable' });
    }

    const hasValidDeliveryAddress = adresseLivraison &&
      typeof adresseLivraison.adresse === 'string' && adresseLivraison.adresse.trim() &&
      adresseLivraison.coordonnees &&
      adresseLivraison.coordonnees.lat != null &&
      adresseLivraison.coordonnees.lng != null;

    if (!pickupStation && !hasValidDeliveryAddress) {
      return res.status(400).json({ message: 'Adresse de livraison invalide' });
    }

    const livraison = hasValidDeliveryAddress
      ? {
          libelle: adresseLivraison.libelle,
          adresse: adresseLivraison.adresse,
          coordonnees: {
            lat: adresseLivraison.coordonnees.lat,
            lng: adresseLivraison.coordonnees.lng,
          },
        }
      : pickupStation
      ? {
          libelle: pickupStation.nom,
          adresse: pickupStation.adresse || pickupStation.ville || 'Station de retrait',
          coordonnees: {
            lat: pickupStation.coordonnees?.lat,
            lng: pickupStation.coordonnees?.lng,
          },
        }
      : null;

    if (!livraison || livraison.coordonnees.lat == null || livraison.coordonnees.lng == null) {
      return res.status(400).json({ message: 'Coordonnées de livraison invalides' });
    }

    const commande = await Commande.create({
      client: req.user._id,
      produit: produitId,
      quantite,
      montantTotal,
      adresseLivraison: livraison,
      pickupStation: pickupStation ? pickupStation._id : undefined,
      modePaiement,
      historique: [{ statut: 'en_attente', message: 'Commande créée' }],
    });

    await commande.populate('produit');

    const Livreur = mongoose.model('Livreur');
    // Determine target coordinates (pickup station or livraison address)
    const targetLng = pickupStation ? pickupStation.coordonnees?.lng : commande.adresseLivraison?.coordonnees?.lng;
    const targetLat = pickupStation ? pickupStation.coordonnees?.lat : commande.adresseLivraison?.coordonnees?.lat;

    const livreur = await Livreur.findOne({
      disponible: true,
      actif: true,
      position: {
        $near: {
          $geometry: {
            type: 'Point',
            coordinates: [targetLng, targetLat],
          },
          $maxDistance: 10_000,
        },
      },
    });

    if (livreur) {
      const etaMinutes = Math.max(8, Math.ceil((livreur.distanceKm || 2) * 3));
      commande.livreur = livreur._id;
      commande.statut = 'assigne';
      commande.livraisonEstimee = new Date(Date.now() + etaMinutes * 60_000);
      commande.historique.push({ statut: 'assigne', message: `Livreur ${livreur.nom} assigné` });
      livreur.disponible = false;
      await Promise.all([commande.save(), livreur.save()]);

      // Push FCM client
      if (req.user.fcmToken) {
        await fcm.notifierCommandeConfirmee(req.user.fcmToken, {
          commandeId: commande._id.toString(),
          nomLivreur: livreur.nom,
          etaMinutes,
        });
      }

      // SMS client
      try {
        await sms.sendLivreurAssigne(req.user.telephone, {
          nomLivreur: livreur.nom,
          vehicule: livreur.vehicule,
          etaMinutes,
        });
      } catch (smsErr) {
        console.warn('[SMS] Envoi échoué:', smsErr.message);
      }

      // Push FCM livreur
      if (livreur.fcmToken) {
        await fcm.notifierNouvelleCommandeLivreur(livreur.fcmToken, {
          commandeId: commande._id.toString(),
          adresse: livraison.adresse,
          produit: produit.nom,
          montant: montantTotal,
        });
      }

      const io = req.app.get('io');
      io.to(`commande:${commande._id}`).emit('commande:statut', {
        commandeId: commande._id,
        statut: 'assigne',
        livreur: { id: livreur._id, nom: livreur.nom, telephone: livreur.telephone, note: livreur.note, vehicule: livreur.vehicule },
        livraisonEstimee: commande.livraisonEstimee,
        etaMinutes,
      });

      if (livreur.socketId) {
        io.to(livreur.socketId).emit('nouvelle:commande', {
          commandeId: commande._id,
          client: req.user.nom,
          telephone: req.user.telephone,
          adresse: livraison.adresse,
          produit: produit.nom,
          montant: montantTotal,
          modePaiement,
        });
      }
    } else {
      if (req.user.fcmToken) {
        await fcm.sendToDevice(req.user.fcmToken, {
          title: '⏳ Commande en attente',
          body: 'Aucun livreur disponible. Vous serez notifié dès qu\'un livreur est prêt.',
        }, { type: 'COMMANDE_EN_ATTENTE', commandeId: commande._id.toString() });
      }
    }

    // Ensure the returned commande includes populated nested objects
    await commande.populate('produit', 'nom poids marque imageUrl prix');
    await commande.populate('livreur', 'nom telephone note vehicule');

    res.status(201).json({ success: true, commande });
  } catch (err) {
    next(err);
  }
});

// GET /api/commandes/mes-commandes
router.get('/mes-commandes', async (req, res, next) => {
  try {
    const Commande = mongoose.model('Commande');
    const commandes = await Commande.find({ client: req.user._id })
      .populate('produit', 'nom poids marque imageUrl prix')
      .populate('livreur', 'nom telephone note vehicule')
      .populate('pickupStation', 'nom adresse ville coordonnees')
      .sort({ createdAt: -1 })
      .limit(30);
    res.json({ success: true, commandes });
  } catch (err) { next(err); }
});

// GET /api/commandes/:id
router.get('/:id', async (req, res, next) => {
  try {
    const Commande = mongoose.model('Commande');
    const commande = await Commande.findOne({ _id: req.params.id, client: req.user._id })
      .populate('produit')
      .populate('livreur', 'nom telephone note vehicule position')
      .populate('pickupStation', 'nom adresse ville coordonnees');
    if (!commande) return res.status(404).json({ message: 'Commande introuvable' });
    res.json({ success: true, commande });
  } catch (err) { next(err); }
});

// PATCH /api/commandes/:id/annuler
router.patch('/:id/annuler', async (req, res, next) => {
  try {
    const Commande = mongoose.model('Commande');
    const commande = await Commande.findOne({ _id: req.params.id, client: req.user._id }).populate('livreur');
    if (!commande) return res.status(404).json({ message: 'Commande introuvable' });
    if (!['en_attente', 'confirme', 'assigne'].includes(commande.statut)) {
      return res.status(400).json({ message: 'Impossible d\'annuler : livraison déjà en cours' });
    }
    commande.statut = 'annule';
    commande.historique.push({ statut: 'annule', message: 'Annulée par le client' });
    if (commande.livreur) {
      await mongoose.model('Livreur').findByIdAndUpdate(commande.livreur._id, { disponible: true });
      if (commande.livreur.fcmToken) {
        await fcm.sendToDevice(commande.livreur.fcmToken,
          { title: '❌ Commande annulée', body: 'Le client a annulé la commande.' },
          { type: 'COMMANDE_ANNULEE', commandeId: commande._id.toString() });
      }
    }
    await commande.save();
    req.app.get('io').to(`commande:${commande._id}`).emit('commande:statut', { commandeId: commande._id, statut: 'annule' });
    res.json({ success: true, commande });
  } catch (err) { next(err); }
});

// PATCH /api/commandes/:id/noter-livreur
router.patch('/:id/noter-livreur', async (req, res, next) => {
  try {
    const { note } = req.body;
    if (!note || note < 1 || note > 5) return res.status(400).json({ message: 'Note invalide (1 à 5)' });
    const Commande = mongoose.model('Commande');
    const commande = await Commande.findOne({ _id: req.params.id, client: req.user._id, statut: 'livre' });
    if (!commande) return res.status(404).json({ message: 'Commande introuvable ou non livrée' });
    const livreur = await mongoose.model('Livreur').findById(commande.livreur);
    if (livreur) {
      livreur.note = Math.round(((livreur.note * livreur.nombreCourses + note) / (livreur.nombreCourses + 1)) * 10) / 10;
      livreur.nombreCourses += 1;
      await livreur.save();
    }
    res.json({ success: true, message: 'Merci pour votre évaluation !' });
  } catch (err) { next(err); }
});

module.exports = router;
