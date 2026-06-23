import 'package:flutter/foundation.dart';
import '../models/models.dart';
import 'order_provider.dart';

class CartItem {
  final ProductModel product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  double get total => product.prix * quantity;
}

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);

  int get count => _items.fold(0, (v, e) => v + e.quantity);

  double get total => _items.fold(0.0, (v, e) => v + e.total);

  void add(ProductModel p, {int qty = 1}) {
    final idx = _items.indexWhere((i) => i.product.id == p.id);
    if (idx >= 0) {
      _items[idx].quantity += qty;
    } else {
      _items.add(CartItem(product: p, quantity: qty));
    }
    notifyListeners();
  }

  void remove(String productId) {
    _items.removeWhere((i) => i.product.id == productId);
    notifyListeners();
  }

  void updateQuantity(String productId, int quantity) {
    final idx = _items.indexWhere((i) => i.product.id == productId);
    if (idx >= 0) {
      if (quantity <= 0) {
        _items.removeAt(idx);
      } else {
        _items[idx].quantity = quantity;
      }
      notifyListeners();
    }
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }

  /// Passe les commandes pour chaque item via [orderProvider].
  /// Retourne la liste des commandes créées (ou null si échec pour un item).
  Future<List<dynamic>> placeOrder({
    required OrderProvider orderProvider,
    required Map<String, dynamic> adresseLivraison,
    required String modePaiement,
  }) async {
    final results = <dynamic>[];
    for (final it in List<CartItem>.from(_items)) {
      final commande = await orderProvider.passerCommande(
        produitId: it.product.id,
        quantite: it.quantity,
        adresseLivraison: adresseLivraison,
        modePaiement: modePaiement,
      );
      results.add(commande);
    }
    return results;
  }
}
