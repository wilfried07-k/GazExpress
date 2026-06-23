import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/providers.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _addressCtrl = TextEditingController();
  String _mode = 'cash';

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    // order provider will be read inside the async handler to avoid context issues

    return Scaffold(
      appBar: AppBar(title: const Text('Panier'), backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0,),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (cart.items.isEmpty)
              const Expanded(child: Center(child: Text('Votre panier est vide')))
            else ...[
              Expanded(
                child: ListView.builder(
                  itemCount: cart.items.length,
                  itemBuilder: (ctx, i) {
                    final it = cart.items[i];
                    return ListTile(
                      leading: const Icon(Icons.local_gas_station),
                      title: Text(it.product.nom),
                      subtitle: Text('${it.quantity} × ${it.product.prix.toStringAsFixed(0)} FCFA'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => context.read<CartProvider>().updateQuantity(it.product.id, it.quantity - 1)),
                        IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => context.read<CartProvider>().updateQuantity(it.product.id, it.quantity + 1)),
                      ]),
                    );
                  },
                ),
              ),

              TextField(
                controller: _addressCtrl,
                decoration: const InputDecoration(labelText: 'Adresse de livraison'),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: DropdownButtonFormField<String>(initialValue: _mode, items: const [DropdownMenuItem(value: 'cash', child: Text('Cash')), DropdownMenuItem(value: 'mtn_momo', child: Text('MTN MoMo')), DropdownMenuItem(value: 'orange_money', child: Text('Orange Money'))], onChanged: (v) => setState(()=>_mode = v ?? 'cash'))),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => context.read<CartProvider>().clear(), child: const Text('Vider'))),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton(
                  onPressed: cart.items.isEmpty ? null : _onPlaceOrder,
                  child: Text('Commander · ${cart.total.toStringAsFixed(0)} FCFA'))),
              ])
            ]
          ],
        ),
      ),
    );
  }

  Future<void> _onPlaceOrder() async {
    final cartProv = context.read<CartProvider>();
    final orderProv = context.read<OrderProvider>();
    final addr = {
      'libelle': 'Domicile',
      'adresse': _addressCtrl.text.trim(),
      'coordonnees': {'lat': 0, 'lng': 0},
    };
    final res = await cartProv.placeOrder(orderProvider: orderProv, adresseLivraison: addr, modePaiement: _mode);
    final ok = res.any((r) => r != null);
    if (!mounted) return;
    if (ok) {
      cartProv.clear();
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Erreur lors de la commande')));
    }
  }
}
