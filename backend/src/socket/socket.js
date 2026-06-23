const jwt = require('jsonwebtoken');
const mongoose = require('mongoose');

const initSocket = (io) => {
  // Authentification Socket
  io.use((socket, next) => {
    const token = socket.handshake.auth?.token;
    if (!token) return next(new Error('Auth requise'));
    try {
      const decoded = jwt.verify(token, process.env.JWT_SECRET);
      socket.userId = decoded.id;
      socket.role = decoded.role;
      next();
    } catch {
      next(new Error('Token invalide'));
    }
  });

  io.on('connection', async (socket) => {
    console.log(`🔌 Socket connecté: ${socket.id} (${socket.role})`);

    // Enregistrer le socketId du livreur
    if (socket.role === 'livreur') {
      const Livreur = mongoose.model('Livreur');
      await Livreur.findByIdAndUpdate(socket.userId, { socketId: socket.id });
    }

    // Client rejoint la room de sa commande pour le suivi
    socket.on('rejoindre:commande', ({ commandeId }) => {
      socket.join(`commande:${commandeId}`);
      console.log(`👤 ${socket.userId} suit commande ${commandeId}`);
    });

    // Client ou livreur rejoint la room de chat liée à une commande
    socket.on('join:conversation', ({ commandeId }) => {
      socket.join(`conversation:${commandeId}`);
      console.log(`👤 ${socket.userId} rejoint conversation ${commandeId}`);
    });

    // Livreur met à jour sa position
    socket.on('livreur:position', async ({ lat, lng, commandeId }) => {
      if (socket.role !== 'livreur') return;

      // Mettre à jour en base
      const Livreur = mongoose.model('Livreur');
      await Livreur.findByIdAndUpdate(socket.userId, {
        position: { type: 'Point', coordinates: [lng, lat] },
      });

      // Diffuser aux clients qui suivent cette commande
      if (commandeId) {
        io.to(`commande:${commandeId}`).emit('livreur:position', {
          livreurId: socket.userId,
          lat,
          lng,
          commandeId,
        });
      }
    });

    // Livreur met à jour le statut de la commande
    socket.on('commande:update-statut', async ({ commandeId, statut }) => {
      if (socket.role !== 'livreur') return;

      const Commande = mongoose.model('Commande');
      const statutsValides = ['en_route', 'livre'];
      if (!statutsValides.includes(statut)) return;

      const commande = await Commande.findById(commandeId);
      if (!commande || commande.livreur?.toString() !== socket.userId) return;

      commande.statut = statut;
      commande.historique.push({
        statut,
        message: statut === 'en_route' ? 'Livreur en route' : 'Commande livrée',
      });
      if (statut === 'livre') {
        commande.livraisonEffective = new Date();
        // Libérer le livreur
        const Livreur = mongoose.model('Livreur');
        await Livreur.findByIdAndUpdate(socket.userId, { disponible: true });
      }
      await commande.save();

      io.to(`commande:${commandeId}`).emit('commande:statut', {
        commandeId,
        statut,
        message: commande.historique[commande.historique.length - 1].message,
      });
    });

    socket.on('conversation:message', async ({ commandeId, message }) => {
      const Commande = mongoose.model('Commande');
      const commande = await Commande.findById(commandeId);
      if (!commande) return;

      const isLivreur = socket.role === 'livreur';
      const isClient = socket.role !== 'livreur';
      const callerId = socket.userId;
      const clientId = commande.client?.toString();
      const livreurId = commande.livreur?.toString();

      if ((isClient && callerId !== clientId) || (isLivreur && callerId !== livreurId)) {
        return;
      }

      const Message = mongoose.model('Message');
      const stored = await Message.create({
        commande: commande._id,
        sender: socket.userId,
        senderRole: isLivreur ? 'livreur' : 'client',
        text: message,
      });

      io.to(`conversation:${commandeId}`).emit('conversation:message', {
        _id: stored._id,
        commande: stored.commande,
        sender: stored.sender,
        senderRole: stored.senderRole,
        text: stored.text,
        createdAt: stored.createdAt,
      });
    });

    socket.on('disconnect', async () => {
      console.log(`🔌 Socket déconnecté: ${socket.id}`);
      if (socket.role === 'livreur') {
        const Livreur = mongoose.model('Livreur');
        await Livreur.findByIdAndUpdate(socket.userId, { socketId: null });
      }
    });
  });
};

module.exports = { initSocket };
