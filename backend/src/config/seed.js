require('dotenv').config({ path: '../.env' });
const mongoose = require('mongoose');

const produits = [
  { nom: 'Bouteille Gaz 6 kg', poids: 6, prix: 7600, marque: 'BOCOM', disponible: true, description: 'Gaz domestique 6 kg - bon rapport qualité/prix', imageUrl: 'assets/images/bocom-6kg.png' },
  { nom: 'Bouteille Gaz 12.5 kg', poids: 12.5, prix: 15000, marque: 'BOCOM', disponible: true, description: 'Gaz 12.5 kg pour usage familial', imageUrl: 'assets/images/bocom-12_5kg.png' },
  { nom: 'Bouteille Gaz 6 kg', poids: 6, prix: 7700, marque: 'Total Gaz', disponible: true, description: 'Bouteille Total Gaz 6kg', imageUrl: 'assets/images/totalgaz-6kg.png' },
  { nom: 'Bouteille Gaz 12.5 kg', poids: 12.5, prix: 15200, marque: 'Total Gaz', disponible: true, description: 'Bouteille Total Gaz 12.5kg', imageUrl: 'assets/images/totalgaz-12_5kg.png' },
  { nom: 'Bouteille Gaz 6 kg', poids: 6, prix: 7550, marque: 'Tradex', disponible: true, description: 'Bouteille Tradex 6kg', imageUrl: 'assets/images/tradex-6kg.png' },
  { nom: 'Bouteille Gaz 12.5 kg', poids: 12.5, prix: 14900, marque: 'Tradex', disponible: true, description: 'Bouteille Tradex 12.5kg', imageUrl: 'assets/images/tradex-12_5kg.png' },
  { nom: 'Bouteille Gaz 6 kg', poids: 6, prix: 7650, marque: 'Sodigaz', disponible: true, description: 'Bouteille Sodigaz 6kg', imageUrl: 'assets/images/sodigaz-6kg.png' },
  { nom: 'Bouteille Gaz 6 kg', poids: 6, prix: 7800, marque: 'Isogaz', disponible: true, description: 'Bouteille Isogaz 6kg', imageUrl: 'assets/images/isogaz-6kg.png' },
  { nom: 'Bouteille Gaz 25 kg', poids: 25, prix: 27000, marque: 'SNH Gaz', disponible: true, description: 'Usage semi-commercial ou petite restauration', imageUrl: 'assets/images/snh-25kg.png' },
];

const livreurs = [
  { nom: 'Alain Mbarga', telephone: '+237677001001', vehicule: 'Moto', note: 4.9, disponible: true, actif: true, position: { type: 'Point', coordinates: [11.5148, 3.8680] } },
  { nom: 'Brice Kamga', telephone: '+237677002002', vehicule: 'Camionnette', note: 4.6, disponible: true, actif: true, position: { type: 'Point', coordinates: [11.5200, 3.8700] } },
  { nom: 'Céline Atangana', telephone: '+237677003003', vehicule: 'Camion', note: 5.0, disponible: true, actif: true, position: { type: 'Point', coordinates: [11.5100, 3.8600] } },
  { nom: 'David Nkomo', telephone: '+237677004004', vehicule: 'Moto', note: 4.7, disponible: false, actif: true, position: { type: 'Point', coordinates: [11.5300, 3.8750] } },
];

const stations = [
  {
    nom: 'Tradex Bastos',
    adresse: 'Bastos, Yaoundé',
    ville: 'Yaoundé',
    coordonnees: { lat: 3.8540, lng: 11.5170 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=Tradex+Bastos',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=3.8540,11.5170',
  },
  {
    nom: 'TotalEnergies Djoungolo',
    adresse: 'Djoungolo, Yaoundé',
    ville: 'Yaoundé',
    coordonnees: { lat: 3.8620, lng: 11.5110 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=TotalEnergies+Djoungolo',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=3.8620,11.5110',
  },
  {
    nom: 'Tradex Nsam',
    adresse: 'Nsam, Yaoundé',
    ville: 'Yaoundé',
    coordonnees: { lat: 3.8740, lng: 11.5110 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=Tradex+Nsam',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=3.8740,11.5110',
  },
  {
    nom: 'Vogt Tradex Fuel Station',
    adresse: 'Yaoundé',
    ville: 'Yaoundé',
    coordonnees: { lat: 3.8480, lng: 11.5040 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=Vogt+Tradex',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=3.8480,11.5040',
  },
  {
    nom: 'Tradex Ngoyé à Kribi',
    adresse: 'Ngoyé, Kribi',
    ville: 'Kribi',
    coordonnees: { lat: 2.9459, lng: 9.9120 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=Tradex+Kribi',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=2.9459,9.9120',
  },
  {
    nom: 'TotalEnergies BAMENDA 2',
    adresse: 'Bamenda',
    ville: 'Bamenda',
    coordonnees: { lat: 5.9631, lng: 10.1587 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=TotalEnergies+Bamenda+2',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=5.9631,10.1587',
  },
  {
    nom: 'TotalEnergies Centre à Ngaoundéré',
    adresse: 'Ngaoundéré centre',
    ville: 'Ngaoundéré',
    coordonnees: { lat: 7.3280, lng: 13.5800 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=TotalEnergies+Ngaoundere',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=7.3280,13.5800',
  },
  {
    nom: 'TotalEnergies MEIGANGA',
    adresse: 'Meiganga',
    ville: 'Meiganga',
    coordonnees: { lat: 6.4820, lng: 13.4240 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=TotalEnergies+Meiganga',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=6.4820,13.4240',
  },
  {
    nom: 'TotalEnergies BAFANG CENTRE',
    adresse: 'Bafang centre',
    ville: 'Bafang',
    coordonnees: { lat: 5.1030, lng: 10.3580 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=TotalEnergies+Bafang',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=5.1030,10.3580',
  },
  {
    nom: 'Tradex Petrol Station (Douala)',
    adresse: 'Douala centre',
    ville: 'Douala',
    coordonnees: { lat: 4.0488, lng: 9.7046 },
    estime: true,
    imageUrl: 'https://via.placeholder.com/160x120.png?text=Tradex+Douala',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=4.0488,9.7046',
  },
  {
    nom: 'Station Tradex Yassa',
    adresse: 'Yassa, Douala',
    ville: 'Douala',
    imageUrl: 'https://via.placeholder.com/160x120.png?text=Station+Tradex+Yassa',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=Douala+Yassa',
  },
  {
    nom: 'TotalEnergies FOUDA',
    adresse: 'Fouda',
    ville: 'Yaoundé',
    imageUrl: 'https://via.placeholder.com/160x120.png?text=TotalEnergies+Fouda',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=Yaounde+Fouda',
  },
  {
    nom: 'TotalEnergies Odza',
    adresse: 'Odza',
    ville: 'Yaoundé',
    imageUrl: 'https://via.placeholder.com/160x120.png?text=TotalEnergies+Odza',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=Yaounde+Odza',
  },
  {
    nom: 'StarGas Cameroun',
    adresse: '',
    ville: '',
    imageUrl: 'https://via.placeholder.com/160x120.png?text=StarGas+Cameroun',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=StarGas+Cameroun',
  },
  {
    nom: 'Gaz du Cameroun',
    adresse: '',
    ville: '',
    imageUrl: 'https://via.placeholder.com/160x120.png?text=Gaz+du+Cameroun',
    linkUrl: 'https://www.google.com/maps/search/?api=1&query=Gaz+du+Cameroun',
  },
];

async function seed() {
  const mongoUri = process.env.MONGO_URI || process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/gazlivraison';
  await mongoose.connect(mongoUri);
  console.log('✅ Connecté à MongoDB', mongoUri);

  // Créer les schémas inline pour le seed
  const ProduitSchema = new mongoose.Schema({ nom: String, poids: Number, prix: Number, marque: String, disponible: Boolean, description: String, imageUrl: String });
  const LivreurSchema = new mongoose.Schema({ nom: String, telephone: String, vehicule: String, note: Number, disponible: Boolean, actif: Boolean, position: { type: { type: String }, coordinates: [Number] } });
  LivreurSchema.index({ position: '2dsphere' });

  const Produit = mongoose.models.Produit || mongoose.model('Produit', ProduitSchema);
  const Livreur = mongoose.models.Livreur || mongoose.model('Livreur', LivreurSchema);
  const StationSchema = new mongoose.Schema({
    nom: String,
    adresse: String,
    ville: String,
    coordonnees: { lat: Number, lng: Number },
    estime: { type: Boolean, default: true },
    imageUrl: String,
    linkUrl: String,
  });
  const Station = mongoose.models.Station || mongoose.model('Station', StationSchema);

  await Produit.deleteMany({});
  await Livreur.deleteMany({});
  await Station.deleteMany({});

  await Produit.insertMany(produits);
  await Livreur.insertMany(livreurs);
  await Station.insertMany(stations);

  console.log(`✅ ${produits.length} produits insérés`);
  console.log(`✅ ${livreurs.length} livreurs insérés`);
  console.log(`✅ ${stations.length} stations insérées`);
  console.log('🎉 Base de données initialisée avec succès !');
  process.exit(0);
}

seed().catch(err => { console.error(err); process.exit(1); });
