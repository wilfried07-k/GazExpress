/**
 * Service Firebase Cloud Messaging (FCM)
 * SDK : firebase-admin v12
 * Documentation : https://firebase.google.com/docs/cloud-messaging/server
 *
 * Prérequis :
 *  1. Créer un projet Firebase Console → https://console.firebase.google.com
 *  2. Paramètres projet → Comptes de service → Générer une clé privée → serviceAccount.json
 *  3. Placer serviceAccount.json dans backend/src/config/
 *  4. Dans Flutter : ajouter le plugin firebase_messaging + google-services.json
 */

const admin = require('firebase-admin');
const path = require('path');

// ──────────────────────────────────────────────────────
// Initialisation (une seule fois au démarrage)
// ──────────────────────────────────────────────────────
let _initialized = false;

function initFirebase() {
  if (_initialized || admin.apps.length > 0) return;

  const serviceAccountPath = process.env.GOOGLE_APPLICATION_CREDENTIALS
    ? path.resolve(process.cwd(), process.env.GOOGLE_APPLICATION_CREDENTIALS)
    : path.join(__dirname, '../config/serviceAccount.json');

  admin.initializeApp({
    credential: admin.credential.cert(require(serviceAccountPath)),
  });

  _initialized = true;
  console.log('🔥 Firebase Admin SDK initialisé');
}

// Appel automatique au chargement du module
try {
  initFirebase();
} catch (err) {
  console.warn('⚠️  Firebase non initialisé (serviceAccount.json absent) :', err.message);
}

// ──────────────────────────────────────────────────────
// Envoi d'une notification à un token FCM unique
// ──────────────────────────────────────────────────────
/**
 * @param {string} fcmToken   - Token FCM de l'appareil
 * @param {object} notif      - { title, body }
 * @param {object} data       - Données supplémentaires (strings only)
 */
async function sendToDevice(fcmToken, notif, data = {}) {
  if (!fcmToken) return;
  if (!_initialized && admin.apps.length === 0) {
    console.warn('[FCM] Non initialisé — notification ignorée');
    return;
  }

  // Convertir toutes les valeurs data en string (exigence FCM)
  const stringData = Object.fromEntries(
    Object.entries(data).map(([k, v]) => [k, String(v)])
  );

  const message = {
    token: fcmToken,
    notification: {
      title: notif.title,
      body: notif.body,
    },
    data: stringData,
    android: {
      priority: 'high',
      notification: {
        sound: 'default',
        channelId: 'gazexpress_livraison',
        icon: 'ic_notification',
        color: '#FF6B35',
      },
    },
    apns: {
      payload: {
        aps: {
          sound: 'default',
          badge: 1,
        },
      },
    },
  };

  try {
    const response = await admin.messaging().send(message);
    console.log(`🔔 FCM envoyé [${fcmToken.slice(0, 20)}...]:`, response);
    return response;
  } catch (err) {
    // Token invalide ou expiré → le supprimer de la base
    if (
      err.code === 'messaging/registration-token-not-registered' ||
      err.code === 'messaging/invalid-registration-token'
    ) {
      console.warn(`[FCM] Token invalide, à supprimer: ${fcmToken.slice(0, 20)}...`);
      return { tokenInvalide: true };
    }
    console.error('[FCM] Erreur envoi:', err.message);
    throw err;
  }
}

// ──────────────────────────────────────────────────────
// Envoi à plusieurs appareils (multicast)
// ──────────────────────────────────────────────────────
async function sendToMultiple(fcmTokens, notif, data = {}) {
  if (!fcmTokens?.length) return;

  const stringData = Object.fromEntries(
    Object.entries(data).map(([k, v]) => [k, String(v)])
  );

  const message = {
    tokens: fcmTokens,
    notification: { title: notif.title, body: notif.body },
    data: stringData,
    android: { priority: 'high' },
  };

  const res = await admin.messaging().sendEachForMulticast(message);
  console.log(`🔔 FCM multicast: ${res.successCount} succès, ${res.failureCount} échecs`);
  return res;
}

// ──────────────────────────────────────────────────────
// Notifications métier GazExpress
// ──────────────────────────────────────────────────────

/** Commande confirmée et livreur trouvé */
async function notifierCommandeConfirmee(fcmToken, { commandeId, nomLivreur, etaMinutes }) {
  return sendToDevice(
    fcmToken,
    {
      title: '✅ Commande confirmée !',
      body: `${nomLivreur} prend votre commande. Arrivée dans ~${etaMinutes} min.`,
    },
    { type: 'COMMANDE_CONFIRMEE', commandeId }
  );
}

/** Livreur en route */
async function notifierLivreurEnRoute(fcmToken, { commandeId, nomLivreur, etaMinutes }) {
  return sendToDevice(
    fcmToken,
    {
      title: '🚛 Votre livreur est en route !',
      body: `${nomLivreur} arrive dans environ ${etaMinutes} min. Restez disponible.`,
    },
    { type: 'LIVREUR_EN_ROUTE', commandeId }
  );
}

/** Livreur arrivé / livraison effectuée */
async function notifierLivraisonEffectuee(fcmToken, { commandeId, montant, modePaiement }) {
  const bodyPaiement =
    modePaiement === 'cash'
      ? `Préparez ${Number(montant).toLocaleString('fr-FR')} FCFA en cash.`
      : `Paiement de ${Number(montant).toLocaleString('fr-FR')} FCFA effectué.`;

  return sendToDevice(
    fcmToken,
    {
      title: '🎉 Votre gaz est arrivé !',
      body: bodyPaiement,
    },
    { type: 'LIVRAISON_EFFECTUEE', commandeId }
  );
}

/** Commande annulée */
async function notifierCommandeAnnulee(fcmToken, { commandeId, raison }) {
  return sendToDevice(
    fcmToken,
    {
      title: '❌ Commande annulée',
      body: raison || 'Votre commande a été annulée. Contactez le support si besoin.',
    },
    { type: 'COMMANDE_ANNULEE', commandeId }
  );
}

/** Nouvelle commande disponible pour le livreur */
async function notifierNouvelleCommandeLivreur(fcmToken, { commandeId, adresse, produit, montant }) {
  return sendToDevice(
    fcmToken,
    {
      title: '📦 Nouvelle commande !',
      body: `${produit} → ${adresse}. Montant: ${Number(montant).toLocaleString('fr-FR')} FCFA`,
    },
    { type: 'NOUVELLE_COMMANDE', commandeId, adresse, montant }
  );
}

/** Paiement Mobile Money confirmé */
async function notifierPaiementConfirme(fcmToken, { commandeId, montant, operateur }) {
  return sendToDevice(
    fcmToken,
    {
      title: `💳 Paiement ${operateur} confirmé`,
      body: `${Number(montant).toLocaleString('fr-FR')} FCFA reçus. Merci !`,
    },
    { type: 'PAIEMENT_CONFIRME', commandeId }
  );
}

/** Promotion / offre spéciale (envoi groupé) */
async function envoyerPromo(fcmTokens, { titre, message }) {
  return sendToMultiple(fcmTokens, { title: titre, body: message }, { type: 'PROMO' });
}

module.exports = {
  sendToDevice,
  sendToMultiple,
  notifierCommandeConfirmee,
  notifierLivreurEnRoute,
  notifierLivraisonEffectuee,
  notifierCommandeAnnulee,
  notifierNouvelleCommandeLivreur,
  notifierPaiementConfirme,
  envoyerPromo,
};
