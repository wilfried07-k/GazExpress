import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';

class OrderProvider extends ChangeNotifier {
  final SocketService _socket = SocketService();

  List<ProductModel> _produits = [];
  List<OrderModel> _commandes = [];
  OrderModel? _commandeActive;
  bool _loading = false;
  String? _error;

  List<ProductModel> get produits => _produits;
  List<OrderModel> get commandes => _commandes;
  OrderModel? get commandeActive => _commandeActive;
  bool get loading => _loading;
  String? get error => _error;

  /// Nombre de commandes en cours (badge sur l'onglet)
  int get commandesActives => _commandes
      .where((c) =>
          c.statut == 'en_attente' ||
          c.statut == 'confirme' ||
          c.statut == 'assigne' ||
          c.statut == 'en_route')
      .length;

  // ────────────────────────────────────────────────
  // Charger le catalogue de produits
  // ────────────────────────────────────────────────
  Future<void> chargerProduits() async {
    _setLoading(true);
    try {
      final data = await ApiService.getProduits();
      _produits = data.map((p) => ProductModel.fromJson(p)).toList();
      _clearError();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  // ────────────────────────────────────────────────
  // Charger l'historique des commandes
  // ────────────────────────────────────────────────
  Future<void> chargerMesCommandes() async {
    try {
      final data = await ApiService.getMesCommandes();
      _commandes = data.map((c) => OrderModel.fromJson(c)).toList();
      notifyListeners();
    } catch (e) {
      debugPrint('[OrderProvider] chargerMesCommandes: $e');
    }
  }

  // ────────────────────────────────────────────────
  // Passer une commande
  // ────────────────────────────────────────────────
  Future<OrderModel?> passerCommande({
    required String produitId,
    required int quantite,
    required Map<String, dynamic> adresseLivraison,
    String? pickupStationId,
    required String modePaiement,
  }) async {
    _setLoading(true);
    _clearError();
    try {
      final payload = {
        'produitId': produitId,
        'quantite': quantite,
        'adresseLivraison': adresseLivraison,
        'modePaiement': modePaiement,
      };
      if (pickupStationId != null) payload['pickupStationId'] = pickupStationId;

      final data = await ApiService.creerCommande(payload);

      final commande = OrderModel.fromJson(data['commande']);
      _commandeActive = commande;

      // Ajouter en tête de liste
      _commandes = [commande, ..._commandes];

      // Connecter le socket pour le suivi temps réel
      await _connecterSocket(commande.id);

      notifyListeners();
      return commande;
    } catch (e) {
      _setError(e.toString());
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // ────────────────────────────────────────────────
  // Annuler une commande
  // ────────────────────────────────────────────────
  Future<bool> annulerCommande(String commandeId) async {
    try {
      await ApiService.annulerCommande(commandeId);
      await chargerMesCommandes();
      if (_commandeActive?.id == commandeId) {
        _commandeActive = null;
      }
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ────────────────────────────────────────────────
  // Recharger une commande spécifique
  // ────────────────────────────────────────────────
  Future<void> rechargerCommande(String commandeId) async {
    try {
      final data = await ApiService.getCommande(commandeId);
      final updated = OrderModel.fromJson(data['commande']);
      final idx = _commandes.indexWhere((c) => c.id == commandeId);
      if (idx >= 0) {
        _commandes[idx] = updated;
      }
      if (_commandeActive?.id == commandeId) {
        _commandeActive = updated;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[OrderProvider] rechargerCommande: $e');
    }
  }

  // ────────────────────────────────────────────────
  // Socket.IO — suivi temps réel
  // ────────────────────────────────────────────────
  Future<void> _connecterSocket(String commandeId) async {
    await _socket.connect();
    _socket.suivreCommande(commandeId);

    _socket.onStatutChange = (data) {
      debugPrint('[Socket] Statut commande: ${data['statut']}');
      rechargerCommande(data['commandeId'] ?? commandeId);
    };

    _socket.onPositionLivreur = (data) {
      // La position est mise à jour dans le TrackingScreen via le même socket
      debugPrint(
          '[Socket] Position livreur: ${data['lat']}, ${data['lng']}');
    };

    _socket.onCommandeAssignee = (data) {
      debugPrint('[Socket] Commande assignée: ${data['commandeId']}');
      rechargerCommande(data['commandeId'] ?? commandeId);
    };
  }

  void deconnecterSocket() {
    _socket.disconnect();
  }

  // ────────────────────────────────────────────────
  // Helpers
  // ────────────────────────────────────────────────
  void _setLoading(bool v) {
    _loading = v;
    notifyListeners();
  }

  void _setError(String msg) {
    _error = msg.replaceAll('Exception: ', '');
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }

  @override
  void dispose() {
    _socket.disconnect();
    super.dispose();
  }
}
