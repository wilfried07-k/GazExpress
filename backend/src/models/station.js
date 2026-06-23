const mongoose = require('mongoose');

const stationSchema = new mongoose.Schema(
  {
    nom: { type: String, required: true },
    adresse: { type: String },
    ville: { type: String },
    coordonnees: {
      lat: { type: Number },
      lng: { type: Number },
    },
    estime: { type: Boolean, default: true },
    imageUrl: { type: String },
    linkUrl: { type: String },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Station', stationSchema);
