/**
 * Service MTN Mobile Money (MoMo) Cameroun
 * API : MTN MoMo Collection API v1
 * Documentation : https://momodeveloper.mtn.com/api-documentation/collection/
 *
 * Flux :
 *  1. Créer un utilisateur API (sandbox) ou utiliser les credentials fournis
 *  2. POST /collection/token/ → access_token
 *  3. POST /collection/v1_0/requesttopay → déclencher le paiement
 *  4. GET  /collection/v1_0/requesttopay/{referenceId} → vérifier le statut
 *  5. Webhook POST sur callbackUrl → confirmation asynchrone
 */

const axios = require('axios');
const { v4: uuidv4 } = require('uuid');

const MTN_BASE_URL =
  process.env.MTN_MOMO_ENV === 'production'
    ? 'https://proxy.momoapi.mtn.com'
    : 'https://sandbox.momodeveloper.mtn.com';

const COLLECTION_PRIMARY_KEY = process.env.MTN_MOMO_COLLECTION_KEY;
const API_USER_ID = process.env.MTN_MOMO_USER_ID;
const API_KEY = process.env.MTN_MOMO_API_KEY;
const CURRENCY = 'XAF'; // Franc CFA
const ENVIRONMENT = process.env.MTN_MOMO_ENV || 'sandbox';

// ──────────────────────────────────────────────────────
// Token (cache en mémoire)
// ──────────────────────────────────────────────────────
let _tokenCache = { value: null, expiresAt: 0 };

async function getCollectionToken() {
  const now = Date.now();
  if (_tokenCache.value && now < _tokenCache.expiresAt - 60_000) {
    return _tokenCache.value;
  }

  const credentials = Buffer.from(`${API_USER_ID}:${API_KEY}`).toString('base64');

  const res = await axios.post(
    `${MTN_BASE_URL}/collection/token/`,
    {},
    {
      headers: {
        Authorization: `Basic ${credentials}`,
        'Ocp-Apim-Subscription-Key': COLLECTION_PRIMARY_KEY,
      },
    }
  );

  const { access_token, expires_in } = res.data;
  _tokenCache = { value: access_token, expiresAt: now + expires_in * 1000 };
  return access_token;
}

// ──────────────────────────────────────────────────────
// Initier un paiement MoMo (Request to Pay)
// ──────────────────────────────────────────────────────
/**
 * @param {object} params
 * @param {string} params.telephone       - Numéro du payeur (ex: 237677XXXXXX)
 * @param {number} params.montant         - Montant en FCFA
 * @param {string} params.commandeId      - ID interne de la commande
 * @param {string} params.description     - Description affichée sur le téléphone
 * @returns {string} referenceId          - UUID à stocker pour le suivi
 */
async function initierPaiement({ telephone, montant, commandeId, description }) {
  const referenceId = uuidv4();
  const token = await getCollectionToken();

  // Nettoyer le numéro (supprimer le +)
  const msisdn = telephone.replace(/^\+/, '');

  const payload = {
    amount: String(Math.round(montant)),
    currency: CURRENCY,
    externalId: commandeId,
    payer: {
      partyIdType: 'MSISDN',
      partyId: msisdn,
    },
    payerMessage: description || 'Paiement GazExpress',
    payeeNote: `Commande #${commandeId}`,
  };

  await axios.post(`${MTN_BASE_URL}/collection/v1_0/requesttopay`, payload, {
    headers: {
      Authorization: `Bearer ${token}`,
      'X-Reference-Id': referenceId,
      'X-Target-Environment': ENVIRONMENT,
      'X-Callback-Url': process.env.MTN_MOMO_CALLBACK_URL,
      'Ocp-Apim-Subscription-Key': COLLECTION_PRIMARY_KEY,
      'Content-Type': 'application/json',
    },
  });

  console.log(`💳 MTN MoMo: Paiement initié pour ${msisdn}, ref: ${referenceId}`);
  return referenceId;
}

// ──────────────────────────────────────────────────────
// Vérifier le statut d'un paiement
// ──────────────────────────────────────────────────────
/**
 * @param {string} referenceId
 * @returns {{ statut: 'SUCCESSFUL'|'FAILED'|'PENDING', data: object }}
 */
async function verifierStatut(referenceId) {
  const token = await getCollectionToken();

  const res = await axios.get(
    `${MTN_BASE_URL}/collection/v1_0/requesttopay/${referenceId}`,
    {
      headers: {
        Authorization: `Bearer ${token}`,
        'X-Target-Environment': ENVIRONMENT,
        'Ocp-Apim-Subscription-Key': COLLECTION_PRIMARY_KEY,
      },
    }
  );

  return { statut: res.data.status, data: res.data };
}

// ──────────────────────────────────────────────────────
// Vérifier le solde du compte marchand
// ──────────────────────────────────────────────────────
async function verifierSolde() {
  const token = await getCollectionToken();
  const res = await axios.get(`${MTN_BASE_URL}/collection/v1_0/account/balance`, {
    headers: {
      Authorization: `Bearer ${token}`,
      'X-Target-Environment': ENVIRONMENT,
      'Ocp-Apim-Subscription-Key': COLLECTION_PRIMARY_KEY,
    },
  });
  return res.data;
}

// ──────────────────────────────────────────────────────
// Polling de statut (pour paiement cash différé)
// Maximum 12 tentatives sur 2 minutes
// ──────────────────────────────────────────────────────
async function attendreConfirmation(referenceId, maxTentatives = 12) {
  for (let i = 0; i < maxTentatives; i++) {
    await new Promise((r) => setTimeout(r, 10_000)); // Attendre 10s
    const { statut, data } = await verifierStatut(referenceId);

    if (statut === 'SUCCESSFUL') return { success: true, data };
    if (statut === 'FAILED') return { success: false, reason: data.reason, data };

    console.log(`⏳ MTN MoMo: Tentative ${i + 1}/${maxTentatives}, statut: ${statut}`);
  }
  return { success: false, reason: 'TIMEOUT', data: null };
}

module.exports = {
  initierPaiement,
  verifierStatut,
  verifierSolde,
  attendreConfirmation,
};
