const express = require('express');
const router = express.Router();

// GET livreurs proches
router.get('/proches', (req, res) => {
  res.json({
    livreurs: [
      {
        id: 1,
        nom: 'Jean Livre',
        telephone: '690000001',
        latitude: 3.848,
        longitude: 11.502
      },
      {
        id: 2,
        nom: 'Paul Express',
        telephone: '690000002',
        latitude: 3.850,
        longitude: 11.505
      }
    ]
  });
});

module.exports = router;