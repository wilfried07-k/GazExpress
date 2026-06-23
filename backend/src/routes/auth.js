const express = require('express');
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const { generateToken } = require('../middleware/auth');
const smsService = require('../services/smsService');
const router = express.Router();

function publicUser(user) {
  return {
    _id: user._id,
    nom: user.nom,
    telephone: user.telephone || '',
    email: user.email || '',
    adresses: user.adresses || [],
    notifications: user.notifications,
    paymentMethods: user.paymentMethods || [],
  };
}

router.post('/register', async (req, res, next) => {
  try {
    const cleanName = String(req.body.nom || '').trim();
    const cleanEmail = String(req.body.email || '').trim().toLowerCase();
    const cleanPassword = String(req.body.password || '');

    if (cleanName.length < 2) {
      return res.status(400).json({ message: 'Nom complet requis' });
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleanEmail)) {
      return res.status(400).json({ message: 'Adresse email invalide' });
    }
    if (cleanPassword.length < 6) {
      return res.status(400).json({ message: 'Le mot de passe doit contenir au moins 6 caractères' });
    }

    const User = mongoose.model('User');
    const exists = await User.findOne({ email: cleanEmail });
    if (exists) {
      return res.status(409).json({ message: 'Un compte existe déjà avec cet email' });
    }

    const user = await User.create({
      nom: cleanName,
      email: cleanEmail,
      password: await bcrypt.hash(cleanPassword, 10),
    });

    const token = generateToken(user._id, 'client');
    res.status(201).json({ success: true, token, user: publicUser(user) });
  } catch (err) { next(err); }
});

router.post('/login', async (req, res, next) => {
  try {
    const cleanEmail = String(req.body.email || '').trim().toLowerCase();
    const cleanPassword = String(req.body.password || '');

    if (!cleanEmail || !cleanPassword) {
      return res.status(400).json({ message: 'Email et mot de passe requis' });
    }

    const User = mongoose.model('User');
    const user = await User.findOne({ email: cleanEmail }).select('+password');
    if (!user || !user.password) {
      return res.status(401).json({ message: 'Email ou mot de passe incorrect' });
    }

    const valid = await bcrypt.compare(cleanPassword, user.password);
    if (!valid) {
      return res.status(401).json({ message: 'Email ou mot de passe incorrect' });
    }

    const token = generateToken(user._id, 'client');
    res.json({ success: true, token, user: publicUser(user) });
  } catch (err) { next(err); }
});

// POST /api/auth/send-otp
router.post('/send-otp', async (req, res, next) => {
  try {
    const { telephone, nom } = req.body;
    if (!telephone) return res.status(400).json({ message: 'Numéro de téléphone requis' });
    const cleaned = telephone.replace(/\s/g, '');
    const regex = /^(\+237|237)?6[5-9]\d{7}$/;
    if (!regex.test(cleaned)) {
      return res.status(400).json({ message: 'Numéro invalide. Format: +237 6XX XXX XXX' });
    }
    const User = mongoose.model('User');
    const trimmedName = nom && String(nom).trim() ? String(nom).trim() : '';
    const user = await User.findOne({ telephone: cleaned });

    if (!user && !trimmedName) {
      return res.status(404).json({
        message: 'Aucun compte avec ce numéro. Choisissez Inscription pour créer un compte.',
      });
    }

    const otp = await smsService.sendOtp(cleaned);
    const otpExpires = new Date(Date.now() + 10 * 60 * 1000);

    if (user) {
      user.otp = otp;
      user.otpExpires = otpExpires;
      if (trimmedName) user.nom = trimmedName;
      if (!user.email) {
        user.email = `${cleaned.replace('+', '')}@phone.gazexpress.local`;
      }
      await user.save();
    } else {
      await User.create({
        telephone: cleaned,
        nom: trimmedName,
        email: `${cleaned.replace('+', '')}@phone.gazexpress.local`,
        otp,
        otpExpires,
      });
    }
    res.json({ success: true, message: 'Code OTP envoyé par SMS' });
  } catch (err) { next(err); }
});

// POST /api/auth/verify-otp
router.post('/verify-otp', async (req, res, next) => {
  try {
    const { telephone, code, nom, fcmToken } = req.body;
    if (!telephone || !code) return res.status(400).json({ message: 'Téléphone et code requis' });
    const User = mongoose.model('User');
    const cleaned = telephone.replace(/\s/g, '');
    const user = await User.findOne({ telephone: cleaned });
    if (!user) return res.status(404).json({ message: 'Numéro non enregistré' });
    if (user.otp !== code) return res.status(400).json({ message: 'Code incorrect' });
    if (user.otpExpires < new Date()) return res.status(400).json({ message: 'Code expiré' });
    if (nom && !user.nom) user.nom = nom;
    if (fcmToken) user.fcmToken = fcmToken;
    user.otp = undefined;
    user.otpExpires = undefined;
    await user.save();
    const token = generateToken(user._id, 'client');
    res.json({ success: true, token, user: publicUser(user) });
  } catch (err) { next(err); }
});

// POST /api/auth/refresh-fcm
router.post('/refresh-fcm', async (req, res, next) => {
  try {
    const { telephone, fcmToken } = req.body;
    if (!telephone || !fcmToken) return res.status(400).json({ message: 'telephone et fcmToken requis' });
    await mongoose.model('User').findOneAndUpdate({ telephone }, { fcmToken });
    res.json({ success: true });
  } catch (err) { next(err); }
});

module.exports = router;
