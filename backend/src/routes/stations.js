const express = require('express');
const router = express.Router();
const mongoose = require('mongoose');

// On suppose que le modèle `Station` est enregistré (require the file on server start)
const Station = mongoose.models.Station || require('../models/station');

// GET /api/stations - liste publique
router.get('/', async (req, res, next) => {
  try {
    const stations = await mongoose.model('Station').find({}).lean();
    res.json({ stations });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
