import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/order_provider.dart';
import '../../providers/location_provider.dart';
import 'tracking/tracking_screen.dart';

class OrderScreen extends StatefulWidget {
  final ProductModel product;
  const OrderScreen({super.key, required this.product});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  int _qty = 1;
  String _modePaiement = 'cash';
  final _adresseCtrl = TextEditingController();

  double get _total => widget.product.prix * _qty;

  String _formatMontant(double m) => m
      .toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]} ');

  @override
  void initState() {
    super.initState();
    // PrÃ©-remplir l'adresse si GPS disponible
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pos = context.read<LocationProvider>().position;
      if (pos != null) {
        _adresseCtrl.text = 'Ma position actuelle';
      }
    });
  }

  @override
  void dispose() {
    _adresseCtrl.dispose();
    super.dispose();
  }

  Future<void> _commander() async {
    if (_adresseCtrl.text.trim().isEmpty) {
      _showSnack('Veuillez entrer une adresse de livraison');
      return;
    }

    final loc = context.read<LocationProvider>();
    final order = context.read<OrderProvider>();

    final commande = await order.passerCommande(
      produitId: widget.product.id,
      quantite: _qty,
      adresseLivraison: {
        'libelle': 'Domicile',
        'adresse': _adresseCtrl.text.trim(),
        'coordonnees': {
          'lat': loc.position?.latitude ?? 3.866,
          'lng': loc.position?.longitude ?? 11.517,
        },
      },
      modePaiement: _modePaiement,
    );

    if (!mounted) return;

    if (commande != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TrackingScreen(commandeId: commande.id),
        ),
      );
    } else {
      _showSnack(order.error ?? 'Erreur lors de la commande');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red.shade400,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderProv = context.watch<OrderProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F3),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18, color: Color(0xFF1A1A2E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Nouvelle commande',
          style: TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [

          // â”€â”€ Carte produit â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _Card(child: Row(children: [
            Container(
              width: 70, height: 70,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0EB),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(child: Text(_emoji(widget.product.poids),
                  style: const TextStyle(fontSize: 34))),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.product.nom,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Color(0xFF1A1A2E))),
              const SizedBox(height: 2),
              Text(widget.product.marque,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
              const SizedBox(height: 6),
              Text(
                '${_formatMontant(widget.product.prix)} FCFA / bouteille',
                style: const TextStyle(color: Color(0xFFFF6B35), fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ])),
          ])),

          const SizedBox(height: 12),

          // â”€â”€ QuantitÃ© â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _sectionTitle('QuantitÃ©'),
            const SizedBox(height: 14),
            Row(children: [
              _QtyBtn(icon: Icons.remove, onTap: () { if (_qty > 1) setState(() => _qty--); }),
              const SizedBox(width: 20),
              Text('$_qty', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
              const SizedBox(width: 20),
              _QtyBtn(icon: Icons.add, onTap: () { if (_qty < 10) setState(() => _qty++); }),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(
                  '${_formatMontant(_total)} FCFA',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFFFF6B35)),
                ),
                Text('Total', style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
              ]),
            ]),
          ])),

          const SizedBox(height: 12),

          // â”€â”€ Adresse â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _sectionTitle('Adresse de livraison'),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _adresseCtrl,
                style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
                decoration: InputDecoration(
                  hintText: 'Ex: Rue Drouot, Bastos, YaoundÃ©',
                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  prefixIcon: const Icon(Icons.location_on_outlined,
                      color: Color(0xFFFF6B35), size: 20),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  filled: false,
                ),
              ),
            ),
          ])),

          const SizedBox(height: 12),

          // â”€â”€ Paiement â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _sectionTitle('Mode de paiement'),
            const SizedBox(height: 12),
            _PayOption(
              value: 'mtn_momo',
              selected: _modePaiement,
              icon: 'ðŸ“±',
              label: 'MTN Mobile Money',
              sublabel: 'Confirmation sur votre tÃ©lÃ©phone',
              onTap: (v) => setState(() => _modePaiement = v),
            ),
            const SizedBox(height: 8),
            _PayOption(
              value: 'orange_money',
              selected: _modePaiement,
              icon: 'ðŸŸ ',
              label: 'Orange Money',
              sublabel: 'Paiement via page Orange',
              onTap: (v) => setState(() => _modePaiement = v),
            ),
            const SizedBox(height: 8),
            _PayOption(
              value: 'cash',
              selected: _modePaiement,
              icon: 'ðŸ’µ',
              label: 'Paiement cash',
              sublabel: 'Ã€ la livraison',
              onTap: (v) => setState(() => _modePaiement = v),
            ),
          ])),

          const SizedBox(height: 12),

          // â”€â”€ RÃ©sumÃ© â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _Card(child: Column(children: [
            _SummaryRow('Produit', widget.product.nom),
            const SizedBox(height: 8),
            _SummaryRow('QuantitÃ©', '$_qty bouteille${_qty > 1 ? 's' : ''}'),
            const SizedBox(height: 8),
            _SummaryRow('Mode de paiement', _labelPaiement(_modePaiement)),
            Divider(color: Colors.grey.shade100, height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF1A1A2E))),
              Text(
                '${_formatMontant(_total)} FCFA',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Color(0xFFFF6B35)),
              ),
            ]),
          ])),

          const SizedBox(height: 24),

          // â”€â”€ Bouton commander â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: orderProv.loading ? null : _commander,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF6B35),
                foregroundColor: Colors.white,
                disabledBackgroundColor: Color.fromRGBO(255, 107, 53, 0.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: orderProv.loading
                  ? const SizedBox(width: 24, height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(
                      'Commander Â· ${_formatMontant(_total)} FCFA',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
            ),
          ),

          const SizedBox(height: 32),
        ]),
      ),
    );
  }

  Widget _sectionTitle(String t) => Text(t,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF1A1A2E)));

  String _emoji(double p) { if (p <= 6) return 'ðŸ«™'; if (p <= 12.5) return 'ðŸ›¢ï¸'; return 'â›½'; }

  String _labelPaiement(String m) {
    switch (m) {
      case 'mtn_momo':     return 'MTN MoMo';
      case 'orange_money': return 'Orange Money';
      default:             return 'Cash';
    }
  }
}

// â”€â”€ Widgets rÃ©utilisables â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.04), blurRadius: 10, offset: const Offset(0, 3))],
    ),
    child: child,
  );
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 38, height: 38,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFFF6B35), width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: const Color(0xFFFF6B35), size: 20),
    ),
  );
}

class _PayOption extends StatelessWidget {
  final String value, selected, icon, label, sublabel;
  final ValueChanged<String> onTap;
  const _PayOption({required this.value, required this.selected, required this.icon,
      required this.label, required this.sublabel, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final on = value == selected;
    return GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: on ? const Color(0xFFFF6B35) : Colors.grey.shade200, width: on ? 1.5 : 1),
          borderRadius: BorderRadius.circular(12),
          color: on ? const Color(0xFFFFF5F0) : Colors.transparent,
        ),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                fontSize: 13, color: on ? const Color(0xFFFF6B35) : const Color(0xFF1A1A2E))),
            Text(sublabel, style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
          ])),
          if (on) const Icon(Icons.check_circle, color: Color(0xFFFF6B35), size: 18),
        ]),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label, value;
  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF1A1A2E))),
    ],
  );
}
