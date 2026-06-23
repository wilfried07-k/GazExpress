// ═══════════════════════════════════════════════════════
// routes/livreurs.js
// ═══════════════════════════════════════════════════════
const express = require('express');
const mongoose = require('mongoose');
const router = express.Router();

// GET /api/livreurs/proches?lat=X&lng=Y
router.get('/proches', async (req, res, next) => {
  try {
    const { lat, lng } = req.query;
    if (!lat || !lng) return res.status(400).json({ message: 'lat et lng requis' });

    const Livreur = mongoose.model('Livreur');
    const livreurs = await Livreur.aggregate([
      {
        $geoNear: {
          near: { type: 'Point', coordinates: [parseFloat(lng), parseFloat(lat)] },
          distanceField: 'distanceMetres',
          maxDistance: 10000, // 10 km
          query: { disponible: true, actif: true },
          spherical: true,
        },
      },
      {
        $addFields: {
          distanceKm: { $divide: ['$distanceMetres', 1000] },
          // ETA approximatif : 3 min/km pour moto en ville
          etaMinutes: { $ceil: { $multiply: [{ $divide: ['$distanceMetres', 1000] }, 3] } },
        },
      },
      { $limit: 10 },
      { $project: { otp: 0, socketId: 0 } },
    ]);

    res.json({ success: true, livreurs });
  } catch (err) {
    next(err);
  }
});

// PUT /api/livreurs/position — utilisé par l'app livreur
router.put('/position', async (req, res, next) => {
  try {
    const { lat, lng, livreurId } = req.body;
    const Livreur = mongoose.model('Livreur');
    await Livreur.findByIdAndUpdate(livreurId, {
      position: { type: 'Point', coordinates: [lng, lat] },
    });

    // Diffuser la position à la commande en cours
    const Commande = mongoose.model('Commande');
    const commande = await Commande.findOne({
      livreur: livreurId,
      statut: 'en_route',
    });

    if (commande) {
      const io = req.app.get('io');
      io.to(`commande:${commande._id}`).emit('livreur:position', {
        livreurId,
        lat,
        lng,
        commandeId: commande._id,
      });
    }

    res.json({ success: true });
  } catch (err) {
    next(err);
  }
});

module.exports = router;

// ═══════════════════════════════════════════════════════
// routes/produits.js
// ═══════════════════════════════════════════════════════
const express2 = require('express');
const mongoose2 = require('mongoose');
const router2 = express2.Router();

router2.get('/', async (req, res, next) => {
  try {
    const Produit = mongoose2.model('Produit');
    const produits = await Produit.find({ disponible: true }).sort({ poids: 1 });
    res.json({ success: true, produits });
  } catch (err) {
    next(err);
  }
});

router2.get('/:id', async (req, res, next) => {
  try {
    const Produit = mongoose2.model('Produit');
    const produit = await Produit.findById(req.params.id);
    if (!produit) return res.status(404).json({ message: 'Produit introuvable' });
    res.json({ success: true, produit });
  } catch (err) {
    next(err);
  }
});

module.exports = router2;

// ═══════════════════════════════════════════════════════
// routes/users.js
// ═══════════════════════════════════════════════════════
const express3 = require('express');
const mongoose3 = require('mongoose');
const router3 = express3.Router();

router3.get('/profil', async (req, res) => {
  res.json({ success: true, user: req.user });
});

router3.put('/profil', async (req, res, next) => {
  try {
    const { nom, email } = req.body;
    const User = mongoose3.model('User');
    const user = await User.findByIdAndUpdate(
      req.user._id,
      { nom, email },
      { new: true, select: '-otp -otpExpires' }
    );
    res.json({ success: true, user });
  } catch (err) {
    next(err);
  }
});

router3.post('/adresses', async (req, res, next) => {
  try {
    const { libelle, adresse, coordonnees } = req.body;
    const User = mongoose3.model('User');
    const user = await User.findByIdAndUpdate(
      req.user._id,
      { $push: { adresses: { libelle, adresse, coordonnees } } },
      { new: true }
    );
    res.json({ success: true, adresses: user.adresses });
  } catch (err) {
    next(err);
  }
});

router3.delete('/adresses/:adresseId', async (req, res, next) => {
  try {
    const User = mongoose3.model('User');
    const user = await User.findByIdAndUpdate(
      req.user._id,
      { $pull: { adresses: { _id: req.params.adresseId } } },
      { new: true }
    );
    res.json({ success: true, adresses: user.adresses });
  } catch (err) {
    next(err);
  }
});

module.exports = router3;

// ═══════════════════════════════════════════════════════
// routes/paiements.js
// ═══════════════════════════════════════════════════════
const express4 = require('express');
const mongoose4 = require('mongoose');
const router4 = express4.Router();

// Webhook MTN MoMo
router4.post('/mtn/callback', async (req, res, next) => {
  try {
    const { externalId, status } = req.body;
    const Commande = mongoose4.model('Commande');

    const commande = await Commande.findOne({ referenceTransaction: externalId });
    if (!commande) return res.status(404).json({ message: 'Commande introuvable' });

    if (status === 'SUCCESSFUL') {
      commande.statutPaiement = 'paye';
      commande.statut = 'confirme';
      commande.historique.push({ statut: 'confirme', message: 'Paiement MTN MoMo confirmé' });
    } else {
      commande.statutPaiement = 'echoue';
    }

    await commande.save();
    res.json({ success: true });
  } catch (err) {
    next(err);
  }
});

// Webhook Orange Money
router4.post('/orange/callback', async (req, res, next) => {
  try {
    const { order_id, status } = req.body;
    const Commande = mongoose4.model('Commande');
    const commande = await Commande.findById(order_id);
    if (!commande) return res.sendStatus(404);

    commande.statutPaiement = status === 'SUCCESS' ? 'paye' : 'echoue';
    if (status === 'SUCCESS') {
      commande.statut = 'confirme';
      commande.historique.push({ statut: 'confirme', message: 'Paiement Orange Money confirmé' });
    }
    await commande.save();
    res.sendStatus(200);
  } catch (err) {
    next(err);
  }
});

module.exports = router4;
