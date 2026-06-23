/**
 * Service SMS Orange Cameroun
 * Documentation : https://developer.orange.com/apis/sms-cm/overview
 *
 * Flux d'authentification OAuth2 client_credentials :
 *  1. POST /oauth/v2/token  → access_token (valide ~1h)
 *  2. POST /smsmessaging/v1/outbound/{senderAddress}/requests → envoi SMS
 */

const axios = require('axios');

const ORANGE_API_BASE = 'https://api.orange.com';
const SENDER_ADDRESS = process.env.ORANGE_SMS_SENDER_ADDRESS; // ex: 'tel:+237XXXXXXXXX'
const CLIENT_ID = process.env.ORANGE_SMS_CLIENT_ID;
const CLIENT_SECRET = process.env.ORANGE_SMS_CLIENT_SECRET;

// Cache du token en mémoire (évite de le redemander à chaque SMS)
let _tokenCache = { value: null, expiresAt: 0 };

/**
 * Obtenir un access_token Orange valide (avec cache auto-renouvelé)
 */
async function getAccessToken() {
  const now = Date.now();
  if (_tokenCache.value && now < _tokenCache.expiresAt - 60_000) {
    return _tokenCache.value; // Token encore valide (marge 1 min)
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
    }
  );

  const { access_token, expires_in } = res.data;
  _tokenCache = {
    value: access_token,
    expiresAt: now + expires_in * 1000,
  };

  return access_token;
}

/**
 * Envoyer un SMS via Orange Cameroun
 * @param {string} telephone  - Numéro destinataire format international (+237XXXXXXXXX)
 * @param {string} message    - Corps du message (max 160 caractères)
 */
async function sendSms(telephone, message) {
  // Mode développement : afficher dans la console, ne pas appeler l'API
  if (process.env.NODE_ENV !== 'production') {
    console.log(`\n📱 [SMS DEV] → ${telephone}`);
    console.log(`   Message : ${message}\n`);
    return { success: true, dev: true };
  }

  try {
    const token = await getAccessToken();

    // L'adresse d'envoi doit être encodée pour l'URL
    const encodedSender = encodeURIComponent(SENDER_ADDRESS);

    const payload = {
      outboundSMSMessageRequest: {
        address: [`tel:${telephone}`],
        senderAddress: SENDER_ADDRESS,
        outboundSMSTextMessage: { message },
        receiptRequest: {
          // URL de callback pour les accusés de réception (optionnel)
          notifyURL: process.env.ORANGE_SMS_NOTIFY_URL || '',
          callbackData: 'GazExpress',
        },
      },
    };

    const res = await axios.post(
      `${ORANGE_API_BASE}/smsmessaging/v1/outbound/${encodedSender}/requests`,
      payload,
      {
        headers: {
          Authorization: `Bearer ${token}`,
          'Content-Type': 'application/json',
          Accept: 'application/json',
        },
        timeout: 10_000,
      }
    );

    console.log(`✅ SMS envoyé à ${telephone}:`, res.data?.outboundSMSMessageRequest?.resourceURL);
    return { success: true, data: res.data };
  } catch (err) {
    const errData = err.response?.data || err.message;
    console.error(`❌ Erreur envoi SMS Orange à ${telephone}:`, errData);
    throw new Error(`SMS non envoyé : ${JSON.stringify(errData)}`);
  }
}

/**
 * Générer et envoyer un OTP
 * @returns {string} Le code OTP généré (à stocker en base)
 */
async function sendOtp(telephone) {
  const otp = Math.floor(100000 + Math.random() * 900000).toString();
  const message = `GazExpress: Votre code de vérification est ${otp}. Valable 10 minutes. Ne le partagez pas.`;
  await sendSms(telephone, message);
  return otp;
}

/**
 * SMS de confirmation de commande
 */
async function sendConfirmationCommande(telephone, { numeroCommande, produit, eta }) {
  const message = `GazExpress: Commande #${numeroCommande} confirmée ! ${produit} en route. Livraison estimée dans ${eta} min.`;
  return sendSms(telephone, message);
}

/**
 * SMS quand le livreur est assigné
 */
async function sendLivreurAssigne(telephone, { nomLivreur, vehicule, etaMinutes }) {
  const message = `GazExpress: ${nomLivreur} (${vehicule}) prend en charge votre livraison. Arrivée dans ~${etaMinutes} min. Appelez le via l'app.`;
  return sendSms(telephone, message);
}

/**
 * SMS de livraison effectuée
 */
async function sendLivraisonEffectuee(telephone, { montant, modePaiement }) {
  const msg =
    modePaiement === 'cash'
      ? `GazExpress: Votre livraison est arrivée ! Veuillez préparer ${montant} FCFA en cash. Merci !`
      : `GazExpress: Votre livraison est arrivée ! Paiement de ${montant} FCFA effectué. Merci de votre confiance !`;
  return sendSms(telephone, msg);
}

module.exports = {
  sendSms,
  sendOtp,
  sendConfirmationCommande,
  sendLivreurAssigne,
  sendLivraisonEffectuee,
};
