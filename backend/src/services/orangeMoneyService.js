/**
 * Service Orange Money Cameroun
 * API : Orange Money Web Payment (OMWP) v2
 * Documentation : https://developer.orange.com/apis/orange-money-webpay-cm/overview
 *
 * Flux Web Payment :
 *  1. POST /oauth/v2/token                          → access_token
 *  2. POST /orange-money-webpay/cm/v1/webpayment   → initier le paiement → notif_token + pay_token
 *  3. Rediriger l'utilisateur sur l'URL de paiement Orange (dans WebView Flutter)
 *  4. Webhook POST sur notif_url                   → confirmation asynchrone
 *  5. POST /orange-money-webpay/cm/v1/transactionstatus → vérifier le statut manuellement
 */

const axios = require('axios');

const ORANGE_API_BASE = 'https://api.orange.com';
const CLIENT_ID = process.env.ORANGE_MONEY_CLIENT_ID;
const CLIENT_SECRET = process.env.ORANGE_MONEY_CLIENT_SECRET;
const MERCHANT_KEY = process.env.ORANGE_MONEY_MERCHANT_KEY;    // Fourni par Orange
const NOTIF_URL = process.env.ORANGE_MONEY_NOTIF_URL;          // Webhook backend
const RETURN_URL = process.env.ORANGE_MONEY_RETURN_URL;        // Deep link app Flutter
const CANCEL_URL = process.env.ORANGE_MONEY_CANCEL_URL;        // Deep link annulation
const CURRENCY = 'XAF';

// ──────────────────────────────────────────────────────
// Token OAuth2 (cache mémoire)
// ──────────────────────────────────────────────────────
let _tokenCache = { value: null, expiresAt: 0 };

async function getAccessToken() {
  const now = Date.now();
  if (_tokenCache.value && now < _tokenCache.expiresAt - 60_000) {
    return _tokenCache.value;
  }

  const credentials = Buffer.from(`${CLIENT_ID}:${CLIENT_SECRET}`).toString('base64');

  const res = await axios.post(
    `${ORANGE_API_BASE}/oauth/v2/token`,
    'grant_type=client_credentials',
    {
      headers: {
        Authorization: `Basic ${credentials}`,
        'Content-Type': 'application/x-www-form-urlencoded',
        Accept: 'application/json',
      },
      timeout: 10_000,
    }
  );

  const { access_token, expires_in } = res.data;
  _tokenCache = { value: access_token, expiresAt: now + expires_in * 1000 };
  return access_token;
}

// ──────────────────────────────────────────────────────
// Initier un paiement Orange Money
// ──────────────────────────────────────────────────────
/**
 * @param {object} params
 * @param {string} params.commandeId   - ID interne de la commande (order_id)
 * @param {number} params.montant      - Montant en FCFA
 * @param {string} params.description  - Description de la commande
 * @returns {{ paymentUrl, notifToken, payToken }}
 */
async function initierPaiement({ commandeId, montant, description }) {
  const token = await getAccessToken();

  const payload = {
    merchant_key: MERCHANT_KEY,
    currency: CURRENCY,
    order_id: commandeId,
    amount: Math.round(montant),
    return_url: RETURN_URL,      // ex: gazexpress://paiement/succes
    cancel_url: CANCEL_URL,      // ex: gazexpress://paiement/annule
    notif_url: NOTIF_URL,        // ex: https://api.gazexpress.cm/api/paiements/orange/callback
    lang: 'fr',
    reference: `GAZ-${commandeId}`,
  };

  const res = await axios.post(
    `${ORANGE_API_BASE}/orange-money-webpay/cm/v1/webpayment`,
    payload,
    {
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
        Accept: 'application/json',
      },
      timeout: 15_000,
    }
  );

  const { notif_token, pay_token, payment_url, message } = res.data;

  if (!payment_url) {
    throw new Error(`Orange Money: échec initiation — ${message}`);
  }

  console.log(`🟠 Orange Money: Paiement initié, commande=${commandeId}, pay_token=${pay_token}`);

  return {
    paymentUrl: payment_url,   // URL à ouvrir dans le WebView Flutter
    notifToken: notif_token,   // Token pour vérifier le webhook
    payToken: pay_token,       // Token de référence du paiement
  };
}

// ──────────────────────────────────────────────────────
// Vérifier le statut d'une transaction
// ──────────────────────────────────────────────────────
/**
 * @param {string} payToken
 * @returns {{ statut: 'SUCCESS'|'FAILED'|'PENDING', data: object }}
 */
async function verifierStatut(payToken) {
  const token = await getAccessToken();

  const res = await axios.post(
    `${ORANGE_API_BASE}/orange-money-webpay/cm/v1/transactionstatus`,
    { pay_token: payToken },
    {
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      timeout: 10_000,
    }
  );

  const { status, txnid, message } = res.data;
  console.log(`🟠 Orange Money statut [${payToken}]: ${status} — ${message}`);
  return { statut: status, txnid, data: res.data };
}

// ──────────────────────────────────────────────────────
// Valider la signature du webhook entrant
// Orange envoie un notif_token dans le body — à comparer
// avec celui stocké lors de l'initiation
// ──────────────────────────────────────────────────────
function validerWebhook(bodyNotifToken, storedNotifToken) {
  return bodyNotifToken && bodyNotifToken === storedNotifToken;
}

module.exports = {
  initierPaiement,
  verifierStatut,
  validerWebhook,
};
