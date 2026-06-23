const express = require('express');
const mongoose = require('mongoose');
const router = express.Router();

// GET produits
router.get('/', async (req, res, next) => {
  try {
    const Produit = mongoose.model('Produit');
    const produits = await Produit.find({});
    res.json({ produits });
  } catch (err) {
    next(err);
  }
});

module.exports = router;