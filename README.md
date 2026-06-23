# GazExpress 🛢️
Application mobile de localisation et livraison de gaz à domicile au Cameroun.

---

## Architecture

```
gazlivraison/
├── flutter_app/          # App mobile Flutter (client + livreur)
│   ├── lib/
│   │   ├── main.dart
│   │   ├── models/       # UserModel, ProductModel, OrderModel, LivreurModel
│   │   ├── providers/    # AuthProvider, OrderProvider, LocationProvider
│   │   ├── services/     # ApiService, SocketService
│   │   └── screens/
│   │       ├── splash_screen.dart
│   │       ├── auth/login_screen.dart
│   │       ├── home/     # CatalogueTab, MapTab, CommandesTab, ProfilTab
│   │       ├── order/    # OrderScreen
│   │       └── tracking/ # TrackingScreen (carte temps réel)
│   └── pubspec.yaml
│
└── backend/              # API Node.js + Socket.IO
    └── src/
        ├── server.js     # Point d'entrée
        ├── models/       # User, Produit, Livreur, Commande (Mongoose)
        ├── routes/
        │   ├── auth.js       # OTP SMS
        │   ├── commandes.js  # Logique commande + assignation livreur
        │   ├── livreurs.js   # Géolocalisation ($geoNear)
        │   ├── produits.js
        │   ├── users.js
        │   └── paiements.js  # Webhooks MTN MoMo & Orange Money
        ├── middleware/auth.js # JWT
        ├── socket/socket.js  # Temps réel : position, statuts
        └── config/seed.js    # Données initiales
```

---

## Démarrage rapide

### 1. Backend

```bash
cd backend
cp .env.example .env
# Remplir les variables dans .env

npm install
npm run seed        # Initialiser la base de données
npm run dev         # Démarrer en mode développement
```

Prérequis : Node.js 18+, MongoDB 6+

### 2. Flutter

```bash
cd flutter_app
flutter pub get
# Modifier lib/services/api_service.dart : changer baseUrl vers votre IP locale
flutter run
```

Prérequis : Flutter 3.x, Android Studio ou Xcode

---

## Fonctionnalités

### App client
- ✅ Connexion par OTP SMS (sans mot de passe)
- ✅ Catalogue de bouteilles de gaz avec prix
- ✅ Carte des livreurs disponibles en temps réel
- ✅ Commande en 4 étapes (produit → quantité → adresse → paiement)
- ✅ Paiement MTN MoMo, Orange Money, cash
- ✅ Suivi GPS du livreur en temps réel (Socket.IO)
- ✅ Historique des commandes
- ✅ Gestion des adresses enregistrées

### Backend
- ✅ API REST Express.js
- ✅ Authentification JWT + OTP SMS
- ✅ Recherche géospatiale MongoDB ($geoNear) pour livreurs proches
- ✅ Assignation automatique du livreur le plus proche
- ✅ WebSockets (Socket.IO) pour position en temps réel
- ✅ Webhooks paiement MTN & Orange Money
- ✅ Rate limiting, Helmet, CORS

---

## Variables d'environnement clés (.env)

| Variable | Description |
|----------|-------------|
| `MONGODB_URI` | URI de connexion MongoDB |
| `JWT_SECRET` | Secret JWT (min. 32 caractères) |
| `TWILIO_*` | Credentials pour envoi SMS OTP |
| `MTN_MOMO_*` | API MTN Mobile Money |
| `ORANGE_MONEY_*` | API Orange Money |

---

## Déploiement production

### Backend
- **Railway / Render / VPS** : `npm start`
- **MongoDB Atlas** pour la base de données
- Activer HTTPS obligatoirement
- Remplacer `origin: '*'` dans CORS par votre domaine

### Flutter
- `flutter build apk --release` → Google Play Store
- `flutter build ipa` → App Store

---

## Intégrations à compléter

1. **SMS OTP** : Intégrer [Twilio](https://twilio.com) ou l'API SMS Orange Cameroun
2. **MTN MoMo** : [Documentation officielle](https://momodeveloper.mtn.com/)
3. **Orange Money** : API Orange Money Cameroun
4. **Notifications push** : Firebase Cloud Messaging (FCM)
5. **Carte** : OpenStreetMap (gratuit) ou Google Maps (payant)
