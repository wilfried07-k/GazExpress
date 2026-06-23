# Guide d'intégration — SMS, Paiements & Notifications Push

## Vue d'ensemble

```
┌─────────────────────────────────────────────────────────┐
│  App Flutter (client)                                    │
│  ┌──────────┐  ┌──────────────┐  ┌────────────────────┐ │
│  │Login OTP │  │ MTN MoMo     │  │ Firebase Messaging  │ │
│  │(SMS API) │  │ (polling)    │  │ (push notifications)│ │
│  └────┬─────┘  └──────┬───────┘  └─────────┬──────────┘ │
└───────│───────────────│──────────────────────│───────────┘
        │               │                      │
┌───────▼───────────────▼──────────────────────▼───────────┐
│  Backend Node.js                                          │
│  ┌──────────────┐ ┌────────────────┐ ┌────────────────┐  │
│  │ smsService   │ │ mtnMomoService │ │ firebaseService│  │
│  │ (Orange SMS) │ │ orangeMoneyS.  │ │ (FCM Admin SDK)│  │
│  └──────┬───────┘ └───────┬────────┘ └───────┬────────┘  │
└─────────│─────────────────│──────────────────│───────────┘
          │                 │                  │
    Orange SMS API    MTN/Orange APIs     Firebase FCM
```

---

## 1. SMS OTP — Orange Cameroun

### Création du compte développeur

1. Aller sur https://developer.orange.com
2. Créer un compte → **Mes Applications** → Nouvelle application
3. Dans l'application, activer le produit **"SMS Cameroon"**
4. Récupérer `Client ID` et `Client Secret` dans les détails de l'app

### Variables .env

```env
ORANGE_SMS_CLIENT_ID=xxxxxxxxxxxxx
ORANGE_SMS_CLIENT_SECRET=xxxxxxxxxxxxx
ORANGE_SMS_SENDER_ADDRESS=tel:+237XXXXXXXXX   # Numéro Orange homologué
```

### Test en développement

En `NODE_ENV=development`, les SMS sont affichés dans la console. Aucun appel API n'est effectué.

### Test en production (sandbox Orange)

```bash
# Obtenir un token
curl -X POST https://api.orange.com/oauth/v2/token \
  -H "Authorization: Basic BASE64(client_id:client_secret)" \
  -d "grant_type=client_credentials"

# Envoyer un SMS test
curl -X POST https://api.orange.com/smsmessaging/v1/outbound/tel%3A%2B237XXXXXXXXX/requests \
  -H "Authorization: Bearer ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"outboundSMSMessageRequest":{"address":["tel:+237677XXXXXX"],"senderAddress":"tel:+237XXXXXXXXX","outboundSMSTextMessage":{"message":"Test GazExpress"}}}'
```

---

## 2. MTN Mobile Money

### Création du compte développeur

1. Aller sur https://momodeveloper.mtn.com
2. S'inscrire → **Products** → Souscrire à **"Collection"**
3. Récupérer la `Subscription Key` (Primary Key)

### Créer un utilisateur API (sandbox)

```bash
# Étape 1 : Créer un utilisateur API
curl -X POST https://sandbox.momodeveloper.mtn.com/v1_0/apiuser \
  -H "X-Reference-Id: VOTRE_UUID_UNIQUE" \
  -H "Ocp-Apim-Subscription-Key: VOTRE_SUBSCRIPTION_KEY" \
  -H "Content-Type: application/json" \
  -d '{"providerCallbackHost": "https://votre-domaine.cm"}'

# Étape 2 : Générer la clé API
curl -X POST https://sandbox.momodeveloper.mtn.com/v1_0/apiuser/VOTRE_UUID/apikey \
  -H "Ocp-Apim-Subscription-Key: VOTRE_SUBSCRIPTION_KEY"
# → Récupérer l'apiKey dans la réponse
```

### Variables .env

```env
MTN_MOMO_ENV=sandbox              # Changer en "production" pour la prod
MTN_MOMO_COLLECTION_KEY=xxxxxxxxx # Subscription Key du dashboard
MTN_MOMO_USER_ID=votre-uuid       # UUID créé à l'étape 1
MTN_MOMO_API_KEY=xxxxxxxx         # Clé générée à l'étape 2
MTN_MOMO_CALLBACK_URL=https://votre-domaine.cm/api/paiements/mtn/callback
```

### Numéros de test (sandbox)

| Numéro          | Comportement |
|-----------------|--------------|
| 46733123450     | Paiement réussi (SUCCESSFUL) |
| 46733123451     | Paiement refusé (FAILED) |
| 46733123452     | Timeout (PENDING indéfini) |

---

## 3. Orange Money Web Payment

### Création du compte marchand

1. Aller sur https://developer.orange.com
2. Activer **"Orange Money Web Payment CM"** dans votre application
3. Contacter Orange pour obtenir votre **merchant_key** (validation requise)

### Variables .env

```env
ORANGE_MONEY_CLIENT_ID=xxxxxxxxx
ORANGE_MONEY_CLIENT_SECRET=xxxxxxxxx
ORANGE_MONEY_MERCHANT_KEY=xxxxxxxxx   # Fourni par Orange
ORANGE_MONEY_NOTIF_URL=https://votre-domaine.cm/api/paiements/orange/callback
ORANGE_MONEY_RETURN_URL=gazexpress://paiement/succes
ORANGE_MONEY_CANCEL_URL=gazexpress://paiement/annule
```

### Deep links Flutter (Android)

Dans `android/app/src/main/AndroidManifest.xml` :

```xml
<intent-filter>
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="gazexpress" android:host="paiement" />
</intent-filter>
```

---

## 4. Firebase Cloud Messaging (FCM)

### Configuration Firebase

1. Aller sur https://console.firebase.google.com
2. Créer un projet **"GazExpress"**
3. Ajouter une app Android (package : `cm.gazexpress.app`)
4. Télécharger `google-services.json` → placer dans `flutter_app/android/app/`
5. Ajouter une app iOS → télécharger `GoogleService-Info.plist` → placer dans `flutter_app/ios/Runner/`

### Clé de service (backend)

1. Firebase Console → ⚙️ Paramètres du projet → **Comptes de service**
2. Cliquer **Générer une nouvelle clé privée**
3. Enregistrer le JSON sous `backend/src/config/serviceAccount.json`
4. ⚠️ Ne jamais commiter ce fichier (ajouter au `.gitignore`)

### Configuration Flutter

```dart
// Dans main.dart, avant runApp()
WidgetsFlutterBinding.ensureInitialized();
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform, // généré par flutterfire configure
);
await FirebaseService.init();
```

### Commande flutterfire

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=gazexpress
```

### Canal de notification Android

Dans `android/app/src/main/AndroidManifest.xml` :

```xml
<meta-data
    android:name="com.google.firebase.messaging.default_notification_channel_id"
    android:value="gazexpress_livraison" />
```

### Test d'une notification (curl)

```bash
# Récupérer un token FCM depuis l'app puis :
curl -X POST https://fcm.googleapis.com/v1/projects/VOTRE_PROJECT_ID/messages:send \
  -H "Authorization: Bearer $(gcloud auth print-access-token)" \
  -H "Content-Type: application/json" \
  -d '{
    "message": {
      "token": "FCM_TOKEN_DE_LAPPAREIL",
      "notification": {"title": "Test GazExpress", "body": "Notification de test"},
      "data": {"type": "TEST"}
    }
  }'
```

---

## Flux complet d'une commande MTN MoMo

```
Client Flutter                Backend Node.js              MTN MoMo API
     │                              │                            │
     │── POST /commandes ──────────>│                            │
     │<── { commandeId, statut } ───│                            │
     │                              │                            │
     │── POST /paiements/initier ──>│                            │
     │                              │── POST /requesttopay ─────>│
     │                              │<── 202 Accepted ───────────│
     │<── { referenceId, message } ─│                            │
     │                              │                            │
     │  [Polling toutes les 8s]     │                    [MTN envoie notif USSD
     │── GET /paiements/statut ────>│                     au téléphone client]
     │<── { statut: "en_attente" } ─│                            │
     │                              │                            │
     │  [Client confirme sur MTN]   │                            │
     │── GET /paiements/statut ────>│                            │
     │                              │── GET /requesttopay/{id} ─>│
     │                              │<── { status: SUCCESSFUL } ─│
     │<── { statut: "paye" } ───────│                            │
     │                              │── FCM notif ──────────────>│ (Firebase)
     │  [Naviguer vers Tracking]    │                            │
```

---

## Sécurité en production

- ✅ Toujours utiliser HTTPS pour les webhooks
- ✅ Valider le `notif_token` Orange sur chaque webhook
- ✅ Ne jamais exposer `serviceAccount.json` dans le dépôt git
- ✅ Ajouter `.gitignore` : `serviceAccount.json`, `.env`, `*.key`
- ✅ Utiliser des variables d'environnement sur le serveur (Railway, Render, etc.)
- ✅ Rate limiter les endpoints `/send-otp` (max 3 par téléphone par heure)
