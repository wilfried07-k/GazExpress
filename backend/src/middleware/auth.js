const jwt = require('jsonwebtoken');
// On réimporte proprement
const mongoose = require('mongoose');

const authMiddleware = async (req, res, next) => {
  try {
    const header = req.headers.authorization;
    if (!header || !header.startsWith('Bearer ')) {
      return res.status(401).json({ message: 'Token manquant ou invalide' });
    }

    const token = header.split(' ')[1];
    const decoded = jwt.verify(token, process.env.JWT_SECRET);

    // Charger le modèle directement
    const UserModel = mongoose.model('User');
    const user = await UserModel.findById(decoded.id).select('-otp -otpExpires');
    if (!user || !user.actif) {
      return res.status(401).json({ message: 'Utilisateur introuvable ou désactivé' });
    }

    req.user = user;
    next();
  } catch (err) {
    if (err.name === 'JsonWebTokenError') {
      return res.status(401).json({ message: 'Token invalide' });
    }
    if (err.name === 'TokenExpiredError') {
      return res.status(401).json({ message: 'Token expiré, veuillez vous reconnecter' });
    }
    next(err);
  }
};

const livreurMiddleware = async (req, res, next) => {
  try {
    const header = req.headers.authorization;
    if (!header || !header.startsWith('Bearer ')) {
      return res.status(401).json({ message: 'Token manquant' });
    }
    const token = header.split(' ')[1];
    const decoded = jwt.verify(token, process.env.JWT_SECRET);

    if (decoded.role !== 'livreur') {
      return res.status(403).json({ message: 'Accès réservé aux livreurs' });
    }

    const LivreurModel = mongoose.model('Livreur');
    const livreur = await LivreurModel.findById(decoded.id);
    if (!livreur || !livreur.actif) {
      return res.status(401).json({ message: 'Livreur introuvable' });
    }

    req.livreur = livreur;
    next();
  } catch (err) {
    next(err);
  }
};

const generateToken = (id, role = 'client') => {
  return jwt.sign({ id, role }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || '30d',
  });
};

module.exports = { authMiddleware, livreurMiddleware, generateToken };
