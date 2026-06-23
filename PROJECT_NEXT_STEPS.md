# GazExpress - prochaines priorites

## Objectif MVP

Lancer une version simple et fiable pour une premiere zone pilote, par exemple Douala ou Yaounde.

Le parcours prioritaire:

1. Le client se connecte avec son telephone.
2. Le client choisit une bouteille de gaz, la quantite et l'adresse.
3. Le backend cree la commande et cherche un livreur disponible.
4. Le livreur recoit la commande et change les statuts.
5. Le client suit la commande et paie en cash, MTN MoMo ou Orange Money.

## Priorites produit

- Clarifier les roles: client, livreur, station/admin.
- Stabiliser le flux commande avant d'ajouter des fonctions secondaires.
- Ajouter un tableau simple pour les stations/admins: commandes, livreurs, produits, disponibilite.
- Garder le chat comme aide au support, pas comme dependance principale du parcours.

## Priorites techniques

- Ne jamais versionner `.env`, `serviceAccount.json`, `google-services.json` ou `GoogleService-Info.plist`.
- Configurer les URLs Flutter avec `--dart-define` au lieu de modifier le code.
- Mettre `CORS_ORIGIN` en production avec les domaines autorises.
- Tester le flux complet OTP -> commande -> assignation -> suivi -> paiement.
- Ajouter des tests backend sur les routes critiques: auth, commandes, paiements.

## Commandes utiles

Backend:

```bash
cd backend
npm run dev
```

Flutter avec IP locale:

```bash
cd flutter_app
flutter run --dart-define=API_BASE_URL=http://VOTRE_IP:3000/api --dart-define=SOCKET_SERVER_URL=http://VOTRE_IP:3000
```

Production:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://api.votre-domaine.cm/api --dart-define=SOCKET_SERVER_URL=https://api.votre-domaine.cm
```
