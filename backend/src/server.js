require('dotenv').config();

const express = require('express');
const http = require('http');
const { Server } = require('socket.io');
const mongoose = require('mongoose');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');

// Enregistrer les modèles avant les routes/middlewares qui les utilisent.
require('./models/station');
require('./models/models');

// ──────────────────────────────────────────
// Routes
// ──────────────────────────────────────────
const authRoutes = require('./routes/auth');
const userRoutes = require('./routes/users');
const produitRoutes = require('./routes/produits');
const commandeRoutes = require('./routes/commandes');
const livreurRoutes = require('./routes/livreurs');
const paiementRoutes = require('./routes/paiements');
const stationsRoutes = require('./routes/stations');
const messagesRoutes = require('./routes/messages');
const conversationsRoutes = require('./routes/conversations');

// ──────────────────────────────────────────
// Middleware / Socket
// ──────────────────────────────────────────
const { initSocket } = require('./socket/socket');
const { authMiddleware } = require('./middleware/auth');

// ──────────────────────────────────────────
// App setup
// ──────────────────────────────────────────
const app = express();
const server = http.createServer(app);
const corsOrigins = (process.env.CORS_ORIGIN || '*')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);
const corsOptions = {
  origin: corsOrigins.includes('*') ? '*' : corsOrigins,
};

// ──────────────────────────────────────────
// Socket.IO
// ──────────────────────────────────────────
const io = new Server(server, {
  cors: {
    origin: corsOptions.origin,
    methods: ['GET', 'POST'],
  },
});

initSocket(io);
app.set('io', io);

// ──────────────────────────────────────────
// Middlewares globaux
// ──────────────────────────────────────────
app.use(helmet());
app.use(cors(corsOptions));
app.use(morgan('dev'));
app.use(express.json());

// Rate limit
app.use(
  '/api/',
  rateLimit({
    windowMs: 15 * 60 * 1000,
    max: 100,
  })
);

// ──────────────────────────────────────────
// Routes publiques / privées
// ──────────────────────────────────────────
app.use('/api/auth', authRoutes);

// ⚠️ TEMPORAIRE DEBUG (évite erreurs Flutter JSON)
app.use('/api/users', authMiddleware, userRoutes);

app.use('/api/produits', produitRoutes);
app.use('/api/commandes', authMiddleware, commandeRoutes);
app.use('/api/livreurs', authMiddleware, livreurRoutes);
app.use('/api/paiements', authMiddleware, paiementRoutes);
app.use('/api/messages', messagesRoutes);
app.use('/api/conversations', conversationsRoutes);
app.use('/api/stations', stationsRoutes);

// ──────────────────────────────────────────
// Health check
// ──────────────────────────────────────────
app.get('/health', (req, res) => {
  res.json({
    status: 'ok',
    uptime: process.uptime(),
    time: new Date(),
  });
});

// ──────────────────────────────────────────
// Gestion erreurs globale
// ──────────────────────────────────────────
app.use((err, req, res, next) => {
  console.error('❌ Server Error:', err);

  res.status(err.statusCode || 500).json({
    success: false,
    message: err.message || 'Erreur interne serveur',
  });
});

// ──────────────────────────────────────────
// MongoDB connection safe
// ──────────────────────────────────────────
const MONGO_URI = process.env.MONGO_URI || process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/gazlivraison';

async function ensureDatabaseIndexes() {
  const User = mongoose.model('User');
  const indexes = await User.collection.indexes();
  const telephoneIndex = indexes.find((index) => index.name === 'telephone_1');

  if (telephoneIndex && !telephoneIndex.sparse) {
    console.log('🔧 Correction index users.telephone_1 en sparse');
    await User.collection.dropIndex('telephone_1');
  }

  await User.syncIndexes();
}

mongoose
  .connect(MONGO_URI)
  .then(async () => {
    console.log('✅ MongoDB connecté');
    await ensureDatabaseIndexes();

    const PORT = process.env.PORT || 3000;

    server.listen(PORT, () => {
      console.log(`🚀 Serveur démarré sur le port ${PORT}`);
    });
  })
  .catch((err) => {
    console.error('❌ Erreur MongoDB:', err.message);
    process.exit(1);
  });

// ──────────────────────────────────────────
// Export
// ──────────────────────────────────────────
module.exports = { app, io };
