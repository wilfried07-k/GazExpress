import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../providers/order_provider.dart';
import '../../models/models.dart';

class TrackingScreen extends StatefulWidget {
  final String commandeId;
  const TrackingScreen({super.key, required this.commandeId});
  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  bool _satelliteView = false;

  static const _osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _satelliteTileUrl = 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        context.read<OrderProvider>().rechargerCommande(widget.commandeId));
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>();
    OrderModel? commande;
    try { commande = order.commandes.firstWhere((c) => c.id == widget.commandeId); }
    catch (_) { commande = order.commandeActive; }

    final clientLat  = commande?.adresseLivraison.latitude  ?? 3.866;
    final clientLng  = commande?.adresseLivraison.longitude ?? 11.517;
    final livreurLat = commande?.livreur?.latitude  ?? (clientLat  + 0.01);
    final livreurLng = commande?.livreur?.longitude ?? (clientLng + 0.01);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F3),
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios, size: 18, color: Color(0xFF1A1A2E)), onPressed: () => Navigator.pop(context)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Suivi de livraison', style: TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.w700, fontSize: 17)),
            Text(
              _satelliteView ? 'Vue satellite' : 'Vue carte',
              style: const TextStyle(color: Color(0xFF5F6368), fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _satelliteView ? Icons.map : Icons.satellite_alt,
              color: const Color(0xFFFF6B35),
            ),
            onPressed: () {
              setState(() {
                _satelliteView = !_satelliteView;
              });
            },
          ),
          IconButton(icon: const Icon(Icons.chat_bubble_outline, color: Color(0xFFFF6B35)), onPressed: () {
            if (commande != null) {
              Navigator.pushNamed(context, '/chat', arguments: commande.id);
            }
          }),
          IconButton(icon: const Icon(Icons.refresh, color: Color(0xFFFF6B35)), onPressed: () => order.rechargerCommande(widget.commandeId)),
        ],
      ),
      body: Column(children: [
        // Carte
        Expanded(flex: 3, child: FlutterMap(
          options: MapOptions(initialCenter: LatLng(clientLat, clientLng), initialZoom: 14),
          children: [
            TileLayer(
              urlTemplate: _satelliteView ? _satelliteTileUrl : _osmTileUrl,
              userAgentPackageName: 'cm.gazexpress.app',
            ),
            PolylineLayer<Object>(polylines: [
              Polyline<Object>(
                points: [LatLng(livreurLat, livreurLng), LatLng(clientLat, clientLng)],
                color: const Color(0xFFFF6B35),
                strokeWidth: 3,
                pattern: StrokePattern.dashed(segments: [10, 6]),
              ),
            ]),
            MarkerLayer(markers: [
              Marker(point: LatLng(clientLat, clientLng), width: 50, height: 60,
                child: Column(children: [
                  Container(width: 36, height: 36,
                    decoration: BoxDecoration(color: const Color(0xFF1A1A2E), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5),
                      boxShadow: const [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.2), blurRadius: 8)]),
                    child: const Icon(Icons.home, color: Colors.white, size: 18)),
                  Container(width: 2, height: 10, color: const Color(0xFF1A1A2E)),
                ])),
              if (commande?.livreur != null)
                Marker(point: LatLng(livreurLat, livreurLng), width: 60, height: 70,
                  child: Column(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8),
                        boxShadow: const [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.1), blurRadius: 6)]),
                      child: Text('${commande?.livreur?.etaMinutes ?? '?'}min',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF2ECC71)))),
                    const SizedBox(height: 2),
                    Container(width: 36, height: 36,
                      decoration: BoxDecoration(color: const Color(0xFF2ECC71), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: const [BoxShadow(color: Color.fromRGBO(46, 204, 113, 0.4), blurRadius: 10)]),
                      child: const Icon(Icons.delivery_dining, color: Colors.white, size: 20)),
                  ])),
            ]),
          ],
        )),

        // Panneau
        Expanded(flex: 2, child: Container(
          decoration: const BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, -4))]),
          child: commande == null
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF6B35)))
            : _Panel(commande: commande, onAnnuler: () => _annuler(commande!.id)),
        )),
      ]),
    );
  }

  void _annuler(String id) {
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Annuler la commande ?'),
      content: const Text('Cette action est irréversible.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Non', style: TextStyle(color: Colors.grey))),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            await context.read<OrderProvider>().annulerCommande(id);
            if (mounted) Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), minimumSize: const Size(80, 40)),
          child: const Text('Oui, annuler')),
      ],
    ));
  }
}

class _Panel extends StatelessWidget {
  final OrderModel commande;
  final VoidCallback onAnnuler;
  const _Panel({required this.commande, required this.onAnnuler});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 14),
        Row(children: [
          _Badge(statut: commande.statut),
          const Spacer(),
          if (commande.livreur != null)
            Text('~${commande.livreur!.etaMinutes} min',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
        ]),
        const SizedBox(height: 14),
        if (commande.livreur != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFF8F6F3), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Container(width: 46, height: 46,
                decoration: BoxDecoration(color: const Color(0xFFE8F8F0), borderRadius: BorderRadius.circular(13)),
                child: Center(child: Text(commande.livreur!.vehicule == 'Moto' ? '🏍️' : '🚛', style: const TextStyle(fontSize: 22)))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(commande.livreur!.nom, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF1A1A2E))),
                Text('⭐ ${commande.livreur!.note} · ${commande.livreur!.vehicule}', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ])),
              Container(width: 42, height: 42,
                decoration: BoxDecoration(color: const Color(0xFFFF6B35), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.phone, color: Colors.white, size: 20)),
            ]),
          ),
          const SizedBox(height: 14),
        ],
        _Timeline(statut: commande.statut),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.location_on, color: Color(0xFFFF6B35), size: 16),
          const SizedBox(width: 6),
          Expanded(child: Text(commande.adresseLivraison.adresse, style: TextStyle(fontSize: 12, color: Colors.grey.shade600))),
        ]),
        if (commande.statut == 'en_attente' || commande.statut == 'confirme') ...[
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, height: 44,
            child: OutlinedButton(
              onPressed: onAnnuler,
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: BorderSide(color: Colors.red.shade300),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Annuler la commande', style: TextStyle(fontWeight: FontWeight.w600)))),
        ],
      ]),
    );
  }
}

class _Badge extends StatelessWidget {
  final String statut;
  const _Badge({required this.statut});
  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = _cfg(statut);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: fg)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13)),
      ]));
  }
  (String, Color, Color) _cfg(String s) {
    switch (s) {
      case 'en_attente': return ('En attente',     const Color(0xFFF59E0B), const Color(0xFFFFF8E6));
      case 'confirme':   return ('Confirmé',       const Color(0xFF3B82F6), const Color(0xFFEFF6FF));
      case 'assigne':    return ('Livreur trouvé', const Color(0xFF8B5CF6), const Color(0xFFF5F3FF));
      case 'en_route':   return ('En route 🚛',    const Color(0xFF10B981), const Color(0xFFECFDF5));
      case 'livre':      return ('Livré ✓',        const Color(0xFF22C55E), const Color(0xFFF0FDF4));
      default:           return ('Annulé',         const Color(0xFFEF4444), const Color(0xFFFFF1F0));
    }
  }
}

class _Timeline extends StatelessWidget {
  final String statut;
  const _Timeline({required this.statut});
  static const _steps = [
    ('en_attente','⏳','En attente'),
    ('confirme',  '✅','Confirmé'),
    ('assigne',   '🏍️','Assigné'),
    ('en_route',  '🚛','En route'),
    ('livre',     '🎉','Livré'),
  ];
  int get _idx { final i = _steps.indexWhere((s) => s.$1 == statut); return i < 0 ? 0 : i; }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          final done = (i ~/ 2) < _idx;
          return Expanded(child: Container(height: 2, color: done ? const Color(0xFFFF6B35) : Colors.grey.shade200));
        }
        final si = i ~/ 2;
        final done = si <= _idx;
        final cur  = si == _idx;
        final (_, emoji, label) = _steps[si];
        return Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedContainer(duration: const Duration(milliseconds: 300),
            width: cur ? 32 : 26, height: cur ? 32 : 26,
            decoration: BoxDecoration(color: done ? const Color(0xFFFF6B35) : Colors.grey.shade200, shape: BoxShape.circle,
              boxShadow: cur ? const [BoxShadow(color: Color.fromRGBO(255, 107, 53, 0.4), blurRadius: 8)] : []),
            child: Center(child: Text(emoji, style: TextStyle(fontSize: cur ? 14 : 10)))),
          const SizedBox(height: 4),
          SizedBox(width: 54, child: Text(label, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 9, fontWeight: done ? FontWeight.w600 : FontWeight.w400,
              color: done ? const Color(0xFFFF6B35) : Colors.grey.shade400))),
        ]);
      }),
    );
  }
}