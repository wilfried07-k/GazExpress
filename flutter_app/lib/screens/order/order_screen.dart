import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../tracking/tracking_screen.dart';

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
  StationModel? _selectedStation;

  double get _total => widget.product.prix * _qty;

  String _fmt(double m) => m.toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]} ');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pos = context.read<LocationProvider>().position;
      if (pos != null) _adresseCtrl.text = 'Ma position actuelle';
    });
  }

  @override
  void dispose() { _adresseCtrl.dispose(); super.dispose(); }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _snack('Impossible d’ouvrir le lien');
    }
  }

  Future<void> _commander() async {
    if (_selectedStation == null && _adresseCtrl.text.trim().isEmpty) {
      _snack('Veuillez entrer une adresse de livraison ou choisir une station'); return;
    }
    final loc   = context.read<LocationProvider>();
    final order = context.read<OrderProvider>();
    final commande = await order.passerCommande(
      produitId: widget.product.id,
      quantite: _qty,
      adresseLivraison: {
        'libelle': 'Domicile',
        'adresse': _adresseCtrl.text.trim(),
        'coordonnees': {'lat': loc.position?.latitude ?? 3.866, 'lng': loc.position?.longitude ?? 11.517},
      },
      pickupStationId: _selectedStation?.id,
      modePaiement: _modePaiement,
    );
    if (!mounted) return;
    if (commande != null) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TrackingScreen(commandeId: commande.id)));
    } else {
      _snack(order.error ?? 'Erreur lors de la commande');
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg), backgroundColor: Colors.red.shade400,
      behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))));

  @override
  Widget build(BuildContext context) {
    final orderProv = context.watch<OrderProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F3),
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios, size: 18, color: Color(0xFF1A1A2E)), onPressed: () => Navigator.pop(context)),
        title: const Text('Nouvelle commande', style: TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.w700, fontSize: 17)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          // Produit
          _Card(child: Row(children: [
            Container(width: 70, height: 70,
              decoration: BoxDecoration(color: const Color(0xFFFFF0EB), borderRadius: BorderRadius.circular(14)),
              child: Center(child: Text(_emoji(widget.product.poids), style: const TextStyle(fontSize: 34)))),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.product.nom, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Color(0xFF1A1A2E))),
              const SizedBox(height: 2),
              Text(widget.product.marque, style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
              const SizedBox(height: 6),
              Text('${_fmt(widget.product.prix)} FCFA / bouteille', style: const TextStyle(color: Color(0xFFFF6B35), fontWeight: FontWeight.w600, fontSize: 14)),
            ])),
          ])),
          const SizedBox(height: 12),

          // Quantité
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _title('Quantité'), const SizedBox(height: 14),
            Row(children: [
              _QtyBtn(icon: Icons.remove, onTap: () { if (_qty > 1) setState(() => _qty--); }),
              const SizedBox(width: 20),
              Text('$_qty', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
              const SizedBox(width: 20),
              _QtyBtn(icon: Icons.add, onTap: () { if (_qty < 10) setState(() => _qty++); }),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${_fmt(_total)} FCFA', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFFFF6B35))),
                Text('Total', style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
              ]),
            ]),
          ])),
          const SizedBox(height: 12),

          // Adresse
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _title('Adresse de livraison'), const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12)),
              child: TextField(
                controller: _adresseCtrl,
                style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
                decoration: InputDecoration(
                  hintText: 'Ex: Rue Drouot, Bastos, Yaoundé',
                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  prefixIcon: const Icon(Icons.location_on_outlined, color: Color(0xFFFF6B35), size: 20),
                  border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 14), filled: false),
              ),
            ),
            const SizedBox(height: 8),
            if (_selectedStation != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  _selectedStation!.imageUrl,
                  width: double.infinity,
                  height: 140,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 140,
                    color: const Color(0xFFF5F5F5),
                    child: const Center(child: Icon(Icons.local_gas_station, size: 32, color: Colors.grey)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_selectedStation!.nom, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text('${_selectedStation!.adresse} - ${_selectedStation!.ville}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                ])),
                if (_selectedStation!.linkUrl.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.open_in_new, color: Color(0xFFFF6B35)),
                    onPressed: () => _launchUrl(_selectedStation!.linkUrl),
                  ),
                IconButton(
                  icon: const Icon(Icons.near_me, color: Color(0xFFFF6B35)),
                  onPressed: () {
                    // Optionnel : centrer sur la station si besoin
                  },
                ),
              ]),
              const SizedBox(height: 10),
            ],
            Row(children: [
              Expanded(child: Text(_selectedStation != null ? 'Retrait: ${_selectedStation!.nom}' : 'Pas de station sélectionnée')),
              TextButton(onPressed: () async {
                final stations = context.read<StationProvider>().stations;
                final picked = await showModalBottomSheet<StationModel?>(
                  context: context,
                  builder: (_) => SizedBox(
                    height: 400,
                    child: ListView.builder(
                      itemCount: stations.length,
                      itemBuilder: (c, i) => ListTile(
                        title: Text(stations[i].nom),
                        subtitle: Text(stations[i].adresse),
                        onTap: () => Navigator.of(c).pop(stations[i]),
                      ),
                    ),
                  ),
                );
                if (picked != null) setState(() { _selectedStation = picked; _adresseCtrl.text = ''; });
              }, child: const Text('Choisir station')),
              if (_selectedStation != null) IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _selectedStation = null)),
            ]),
          ])),
          const SizedBox(height: 12),

          // Paiement
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _title('Mode de paiement'), const SizedBox(height: 12),
            _Pay('mtn_momo',    _modePaiement, '📱', 'MTN Mobile Money', 'Confirmation sur téléphone', (v) => setState(() => _modePaiement = v)),
            const SizedBox(height: 8),
            _Pay('orange_money',_modePaiement, '🟠', 'Orange Money',     'Paiement via page Orange',   (v) => setState(() => _modePaiement = v)),
            const SizedBox(height: 8),
            _Pay('cash',        _modePaiement, '💵', 'Paiement cash',    'À la livraison',             (v) => setState(() => _modePaiement = v)),
          ])),
          const SizedBox(height: 12),

          // Résumé
          _Card(child: Column(children: [
            _Row('Produit', widget.product.nom),
            const SizedBox(height: 8),
            _Row('Quantité', '$_qty bouteille${_qty > 1 ? 's' : ''}'),
            const SizedBox(height: 8),
            _Row('Paiement', _labelPay(_modePaiement)),
            Divider(color: Colors.grey.shade100, height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF1A1A2E))),
              Text('${_fmt(_total)} FCFA', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Color(0xFFFF6B35))),
            ]),
          ])),
          const SizedBox(height: 24),

          // Bouton
          SizedBox(width: double.infinity, height: 54,
            child: ElevatedButton(
              onPressed: orderProv.loading ? null : _commander,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF6B35), foregroundColor: Colors.white,
                disabledBackgroundColor: const Color.fromRGBO(255, 107, 53, 0.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0),
              child: orderProv.loading
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : Text('Commander · ${_fmt(_total)} FCFA', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            )),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }

  Widget _title(String t) => Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF1A1A2E)));
  String _emoji(double p) { if (p <= 6) return '🫙'; if (p <= 12.5) return '🛢️'; return '⛽'; }
  String _labelPay(String m) { switch (m) { case 'mtn_momo': return 'MTN MoMo'; case 'orange_money': return 'Orange Money'; default: return 'Cash'; } }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
      boxShadow: [const BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.04), blurRadius: 10, offset: Offset(0, 3))]),
    child: child);
}

class _QtyBtn extends StatelessWidget {
  final IconData icon; final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap,
    child: Container(width: 38, height: 38,
      decoration: BoxDecoration(border: Border.all(color: const Color(0xFFFF6B35), width: 1.5), borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: const Color(0xFFFF6B35), size: 20)));
}

class _Pay extends StatelessWidget {
  final String value, selected, icon, label, sub;
  final ValueChanged<String> onTap;
  const _Pay(this.value, this.selected, this.icon, this.label, this.sub, this.onTap);
  @override
  Widget build(BuildContext context) {
    final on = value == selected;
    return GestureDetector(onTap: () => onTap(value),
      child: AnimatedContainer(duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: on ? const Color(0xFFFF6B35) : Colors.grey.shade200, width: on ? 1.5 : 1),
          borderRadius: BorderRadius.circular(12), color: on ? const Color(0xFFFFF5F0) : Colors.transparent),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 22)), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontWeight: on ? FontWeight.w600 : FontWeight.w500, fontSize: 13,
                color: on ? const Color(0xFFFF6B35) : const Color(0xFF1A1A2E))),
            Text(sub, style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
          ])),
          if (on) const Icon(Icons.check_circle, color: Color(0xFFFF6B35), size: 18),
        ])));
  }
}

class _Row extends StatelessWidget {
  final String l, v;
  const _Row(this.l, this.v);
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Text(l, style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
    Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF1A1A2E))),
  ]);
}