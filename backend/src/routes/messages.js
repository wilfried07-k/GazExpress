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

async function verifyConversationAccess(req, commandeId) {
  const { user, role } = await getCaller(req);
  const Commande = mongoose.model('Commande');
  const commande = await Commande.findById(commandeId).populate('livreur', 'nom');
  if (!commande) {
    const err = new Error('Commande introuvable');
    err.statusCode = 404;
    throw err;
  }

  const isClient = role !== 'livreur';
  const clientId = commande.client?.toString();
  const livreurId = commande.livreur?.toString();
  const callerId = user._id.toString();

  if (isClient && callerId !== clientId) {
    const err = new Error('Accès refusé à cette conversation');
    err.statusCode = 403;
    throw err;
  }
  if (!isClient && callerId !== livreurId) {
    const err = new Error('Accès refusé à cette conversation');
    err.statusCode = 403;
    throw err;
  }

  return { commande, caller: user, role };
}

router.get('/commande/:commandeId', async (req, res, next) => {
  try {
    const { commande, role } = await verifyConversationAccess(req, req.params.commandeId);
    const Message = mongoose.model('Message');
    const myRole = role === 'livreur' ? 'livreur' : 'client';
    await Message.updateMany(
      { commande: commande._id, senderRole: { $ne: myRole }, read: false },
      { read: true }
    );
    const messages = await Message.find({ commande: commande._id }).sort('createdAt');
    res.json({ success: true, messages });
  } catch (err) { next(err); }
});

router.post('/commande/:commandeId', async (req, res, next) => {
  try {
    const { commande, caller, role } = await verifyConversationAccess(req, req.params.commandeId);
    const { text } = req.body;

    if (!text || typeof text !== 'string' || !text.trim()) {
      return res.status(400).json({ message: 'Message requis' });
    }

    const Message = mongoose.model('Message');
    const message = await Message.create({
      commande: commande._id,
      sender: caller._id,
      senderRole: role === 'livreur' ? 'livreur' : 'client',
      text: text.trim(),
    });

    const io = req.app.get('io');
    io.to(`conversation:${commande._id}`).emit('conversation:message', {
      _id: message._id,
      commande: message.commande,
      sender: message.sender,
      senderRole: message.senderRole,
      text: message.text,
      createdAt: message.createdAt,
    });

    res.status(201).json({ success: true, message });
  } catch (err) { next(err); }
});

module.exports = router;
