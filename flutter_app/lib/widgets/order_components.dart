import 'package:flutter/material.dart';
import '../models/models.dart';

class StatusChip extends StatelessWidget {
  final String statut;

  const StatusChip({required this.statut, super.key});

  @override
  Widget build(BuildContext context) {
    final config = _statusConfig(statut);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        config.label,
        style: TextStyle(
          color: config.textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  _StatusConfig _statusConfig(String s) {
    switch (s) {
      case 'en_attente':
        return _StatusConfig('En attente', const Color(0xFFF59E0B), const Color(0xFFFFF8E6));
      case 'confirme':
        return _StatusConfig('Confirmé', const Color(0xFF3B82F6), const Color(0xFFEFF6FF));
      case 'assigne':
        return _StatusConfig('Assigné', const Color(0xFF8B5CF6), const Color(0xFFF5F3FF));
      case 'en_route':
        return _StatusConfig('En route', const Color(0xFF10B981), const Color(0xFFECFDF5));
      case 'livre':
        return _StatusConfig('Livré ✓', const Color(0xFF22C55E), const Color(0xFFF0FDF4));
      case 'annule':
        return _StatusConfig('Annulé', const Color(0xFFEF4444), const Color(0xFFFFF1F0));
      default:
        return _StatusConfig(s, Colors.grey, Colors.grey.shade100);
    }
  }
}

class _StatusConfig {
  final String label;
  final Color textColor;
  final Color background;

  _StatusConfig(this.label, this.textColor, this.background);
}

class OrderCard extends StatelessWidget {
  final OrderModel commande;

  const OrderCard({required this.commande, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0EB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text('🛢️', style: TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        commande.produit.nom,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      Text(
                        'x${commande.quantite} · ${commande.montantTotal.toStringAsFixed(0)} FCFA',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusChip(statut: commande.statut),
              ],
            ),
            const SizedBox(height: 10),
            Divider(color: Colors.grey.shade100, height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 14, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    commande.adresseLivraison.adresse,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (commande.statut == 'en_route' || commande.statut == 'assigne')
                  TextButton(
                    onPressed: () => Navigator.pushNamed(
                      context,
                      '/tracking',
                      arguments: commande.id,
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Suivre →',
                      style: TextStyle(
                        color: Color(0xFFFF6B35),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
