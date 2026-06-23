const mongoose = require('mongoose');

const adresseSchema = new mongoose.Schema({
  libelle: { type: String, required: true },
  adresse: { type: String, required: true },
  coordonnees: {
    lat: { type: Number, required: true },
    lng: { type: Number, required: true },
  },
});

const userSchema = new mongoose.Schema(
  {
    nom: { type: String, required: true, trim: true, default: 'Client GazExpress' },
    telephone: { type: String, unique: true, sparse: true },
    email: { type: String, required: true, unique: true, sparse: true, lowercase: true, trim: true },
    password: { type: String, select: false },
    adresses: [adresseSchema],
    notifications: {
      push: { type: Boolean, default: true },
      sms: { type: Boolean, default: true },
      email: { type: Boolean, default: true },
    },
    fcmToken: String,
    paymentMethods: [
      {
        provider: String,
        label: String,
        details: {},
        isPrimary: { type: Boolean, default: false },
        createdAt: { type: Date, default: Date.now },
      },
    ],
    otp: String,
    otpExpires: Date,
    actif: { type: Boolean, default: true },
  },
  { timestamps: true }
);

const produitSchema = new mongoose.Schema(
  {
    nom: { type: String, required: true },
    poids: { type: Number, required: true },
    prix: { type: Number, required: true },
    marque: { type: String, required: true },
    imageUrl: String,
    disponible: { type: Boolean, default: true },
    description: String,
  },
  { timestamps: true }
);

const livreurSchema = new mongoose.Schema(
  {
    nom: { type: String, required: true },
    telephone: { type: String, required: true, unique: true },
    vehicule: { type: String, enum: ['Moto', 'Camion', 'Camionnette'], default: 'Moto' },
    note: { type: Number, default: 5.0 },
    nombreCourses: { type: Number, default: 0 },
    disponible: { type: Boolean, default: false },
    actif: { type: Boolean, default: true },
    position: {
      type: { type: String, enum: ['Point'], default: 'Point' },
      coordinates: { type: [Number], default: [11.517, 3.866] },
    },
    socketId: String,
    fcmToken: String,
  },
  { timestamps: true }
);

livreurSchema.index({ position: '2dsphere' });

const commandeSchema = new mongoose.Schema(
  {
    client: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    produit: { type: mongoose.Schema.Types.ObjectId, ref: 'Produit', required: true },
    quantite: { type: Number, required: true, min: 1 },
    montantTotal: { type: Number, required: true },
    adresseLivraison: {
      libelle: String,
      adresse: { type: String, required: true },
      coordonnees: {
        lat: { type: Number, required: true },
        lng: { type: Number, required: true },
      },
    },
    pickupStation: { type: mongoose.Schema.Types.ObjectId, ref: 'Station' },
    modePaiement: {
      type: String,
      enum: ['mtn_momo', 'orange_money', 'cash'],
      required: true,
    },
    statutPaiement: {
      type: String,
      enum: ['en_attente', 'paye', 'echoue', 'rembourse'],
      default: 'en_attente',
    },
    statut: {
      type: String,
      enum: ['en_attente', 'confirme', 'assigne', 'en_route', 'livre', 'annule'],
      default: 'en_attente',
    },
    livreur: { type: mongoose.Schema.Types.ObjectId, ref: 'Livreur' },
    livraisonEstimee: Date,
    livraisonEffective: Date,
    referenceTransaction: String,
    historique: [
      {
        statut: String,
        message: String,
        date: { type: Date, default: Date.now },
      },
    ],
  },
  { timestamps: true }
);

const messageSchema = new mongoose.Schema(
  {
    commande: { type: mongoose.Schema.Types.ObjectId, ref: 'Commande', required: true },
    sender: { type: mongoose.Schema.Types.ObjectId, required: true },
    senderRole: {
      type: String,
      enum: ['client', 'livreur'],
      default: 'client',
      required: true,
    },
    text: { type: String, required: true, trim: true },
    read: { type: Boolean, default: false },
  },
  { timestamps: true }
);

module.exports = {
  User: mongoose.models.User || mongoose.model('User', userSchema),
  Produit: mongoose.models.Produit || mongoose.model('Produit', produitSchema),
  Livreur: mongoose.models.Livreur || mongoose.model('Livreur', livreurSchema),
  Commande: mongoose.models.Commande || mongoose.model('Commande', commandeSchema),
  Message: mongoose.models.Message || mongoose.model('Message', messageSchema),
};
