const express = require('express');
const jwt = require('jsonwebtoken');
const mongoose = require('mongoose');

const router = express.Router();

function decodeToken(req) {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    throw { statusCode: 401, message: 'Token manquant ou invalide' };
  }
  const token = header.split(' ')[1];
  return jwt.verify(token, process.env.JWT_SECRET);
}

async function getCaller(req) {
  const decoded = decodeToken(req);
  const isLivreur = decoded.role === 'livreur';
  const Model = isLivreur ? mongoose.model('Livreur') : mongoose.model('User');
  const user = await Model.findById(decoded.id).select('-otp -otpExpires');
  if (!user) {
    throw { statusCode: 401, message: 'Utilisateur introuvable' };
  }
  return { user, role: decoded.role };
}

// GET /api/conversations
// Retourne la liste des commandes du user (client ou livreur)
// avec le dernier message associé (s'il existe)
router.get('/', async (req, res, next) => {
  try {
    const { user, role } = await getCaller(req);
    const isLivreur = role === 'livreur';
    const Commande = mongoose.model('Commande');

    const userId = new mongoose.Types.ObjectId(user._id.toString());
    const match = isLivreur
      ? { livreur: userId }
      : { client: userId };
    const myRole = isLivreur ? 'livreur' : 'client';

    // Aggregate commandes + dernier message
    const conversations = await Commande.aggregate([
      { $match: match },
      {
        $lookup: {
          from: 'messages',
          let: { commandeId: '$_id' },
          pipeline: [
            { $match: { $expr: { $eq: ['$commande', '$$commandeId'] } } },
            { $sort: { createdAt: -1 } },
            { $limit: 1 },
          ],
          as: 'lastMessage',
        },
      },
      {
        $lookup: {
          from: 'messages',
          let: { commandeId: '$_id' },
          pipeline: [
            {
              $match: {
                $expr: {
                  $and: [
                    { $eq: ['$commande', '$$commandeId'] },
                    { $ne: ['$senderRole', myRole] },
                    { $eq: ['$read', false] },
                  ],
                },
              },
            },
            { $count: 'count' },
          ],
          as: 'unreadMessages',
        },
      },
      {
        $lookup: {
          from: 'users',
          localField: 'client',
          foreignField: '_id',
          as: 'clientProfile',
        },
      },
      {
        $lookup: {
          from: 'livreurs',
          localField: 'livreur',
          foreignField: '_id',
          as: 'livreurProfile',
        },
      },
      {
        $project: {
          _id: 1,
          produit: 1,
          montantTotal: 1,
          statut: 1,
          livreur: {
            $let: {
              vars: { profile: { $arrayElemAt: ['$livreurProfile', 0] } },
              in: {
                _id: '$$profile._id',
                nom: '$$profile.nom',
                telephone: '$$profile.telephone',
                vehicule: '$$profile.vehicule',
                note: '$$profile.note',
              },
            },
          },
          client: {
            $let: {
              vars: { profile: { $arrayElemAt: ['$clientProfile', 0] } },
              in: {
                _id: '$$profile._id',
                nom: '$$profile.nom',
                telephone: '$$profile.telephone',
              },
            },
          },
          livraisonEstimee: 1,
          lastMessage: { $arrayElemAt: ['$lastMessage', 0] },
          unreadCount: {
            $ifNull: [{ $arrayElemAt: ['$unreadMessages.count', 0] }, 0],
          },
          updatedAt: 1,
          createdAt: 1,
        },
      },
      { $sort: { updatedAt: -1 } },
    ]).exec();

    res.json({ success: true, conversations });
  } catch (err) { next(err); }
});

module.exports = router;
