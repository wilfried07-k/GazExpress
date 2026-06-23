const express = require('express');
const mongoose = require('mongoose');
const router = express.Router();

// Models should be registered at server start (require models file)

// GET /api/users/profil
router.get('/profil', async (req, res, next) => {
  try {
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id).select('-otp -otpExpires');
    if (!user) return res.status(404).json({ message: 'Utilisateur introuvable' });
    res.json({ user });
  } catch (err) { next(err); }
});

// PUT /api/users/profil
router.put('/profil', async (req, res, next) => {
  try {
    const { nom, email } = req.body;
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id);
    if (!user) return res.status(404).json({ message: 'Utilisateur introuvable' });
    if (nom != null) user.nom = nom;
    if (email != null) user.email = email;
    await user.save();
    res.json({ user });
  } catch (err) { next(err); }
});

// Addresses CRUD
// GET /api/users/adresses
router.get('/adresses', async (req, res, next) => {
  try {
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id).select('adresses');
    res.json({ adresses: user?.adresses || [] });
  } catch (err) { next(err); }
});

// POST /api/users/adresses
router.post('/adresses', async (req, res, next) => {
  try {
    const { libelle, adresse, coordonnees } = req.body;
    if (!libelle || !adresse || !coordonnees || coordonnees.lat == null || coordonnees.lng == null) {
      return res.status(400).json({ message: 'Données d\'adresse invalides' });
    }
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id);
    user.adresses.push({ libelle, adresse, coordonnees });
    await user.save();
    res.status(201).json({ adresses: user.adresses });
  } catch (err) { next(err); }
});

// PUT /api/users/adresses/:id
router.put('/adresses/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const { libelle, adresse, coordonnees } = req.body;
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id);
    const addr = user.adresses.id(id);
    if (!addr) return res.status(404).json({ message: 'Adresse introuvable' });
    if (libelle != null) addr.libelle = libelle;
    if (adresse != null) addr.adresse = adresse;
    if (coordonnees != null) addr.coordonnees = coordonnees;
    await user.save();
    res.json({ adresses: user.adresses });
  } catch (err) { next(err); }
});

// DELETE /api/users/adresses/:id
router.delete('/adresses/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id);
    if (!user) return res.status(404).json({ message: 'Utilisateur introuvable' });
    const existing = user.adresses.some((address) => address._id?.toString() === id);
    if (!existing) return res.status(404).json({ message: 'Adresse introuvable' });
    user.adresses = user.adresses.filter((address) => address._id?.toString() !== id);
    await user.save();
    res.json({ adresses: user.adresses });
  } catch (err) { next(err); }
});

// Notification preferences
// GET /api/users/notifications
router.get('/notifications', async (req, res, next) => {
  try {
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id).select('notifications');
    res.json({ notifications: user?.notifications || { push: true, sms: true, email: true } });
  } catch (err) { next(err); }
});

// PUT /api/users/notifications
router.put('/notifications', async (req, res, next) => {
  try {
    const { push, sms, email } = req.body;
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id);
    user.notifications = Object.assign(user.notifications || {}, { ...(push != null ? { push } : {}), ...(sms != null ? { sms } : {}), ...(email != null ? { email } : {}) });
    await user.save();
    res.json({ user, notifications: user.notifications });
  } catch (err) { next(err); }
});

// Payment methods
// GET /api/users/paiements
router.get('/paiements', async (req, res, next) => {
  try {
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id).select('paymentMethods');
    res.json({ paymentMethods: user?.paymentMethods || [] });
  } catch (err) { next(err); }
});

// POST /api/users/paiements
router.post('/paiements', async (req, res, next) => {
  try {
    const { provider, label, details, isPrimary } = req.body;
    if (!provider) return res.status(400).json({ message: 'Provider requis' });
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id);
    if (isPrimary) {
      user.paymentMethods.forEach((m) => (m.isPrimary = false));
    }
    user.paymentMethods.push({ provider, label, details: details || {}, isPrimary: !!isPrimary });
    await user.save();
    res.status(201).json({ paymentMethods: user.paymentMethods });
  } catch (err) { next(err); }
});

// PATCH /api/users/paiements/:id/primary
router.patch('/paiements/:id/primary', async (req, res, next) => {
  try {
    const { id } = req.params;
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id);
    const pm = user.paymentMethods.id(id);
    if (!pm) return res.status(404).json({ message: 'Moyen de paiement introuvable' });
    user.paymentMethods.forEach((m) => (m.isPrimary = false));
    pm.isPrimary = true;
    await user.save();
    res.json({ paymentMethods: user.paymentMethods });
  } catch (err) { next(err); }
});

// DELETE /api/users/paiements/:id
router.delete('/paiements/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const User = mongoose.model('User');
    const user = await User.findById(req.user._id);
    if (!user) return res.status(404).json({ message: 'Utilisateur introuvable' });
    const existing = user.paymentMethods.some((method) => method._id?.toString() === id);
    if (!existing) return res.status(404).json({ message: 'Moyen de paiement introuvable' });
    user.paymentMethods = user.paymentMethods.filter((method) => method._id?.toString() !== id);
    await user.save();
    res.json({ paymentMethods: user.paymentMethods });
  } catch (err) { next(err); }
});

module.exports = router;