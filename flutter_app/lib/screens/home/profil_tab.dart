import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/profile_components.dart';

class ProfilTab extends StatelessWidget {
  const ProfilTab({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final order = context.watch<OrderProvider>();
    final user = auth.user;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F3),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header profil
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1A1A2E), Color(0xFF2D2D4E)],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  child: Column(
                    children: [
                      // Avatar
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF6B35),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white24, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            _initials(user?.nom ?? 'U'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user?.nom ?? 'Utilisateur',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.telephone ?? '',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Stats
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          StatItem(
                            value: '${order.commandes.length}',
                            label: 'Commandes',
                          ),
                          Container(
                            width: 1,
                            height: 36,
                            color: Colors.white12,
                          ),
                          StatItem(
                            value: user?.adresses.length.toString() ?? '0',
                            label: 'Adresses',
                          ),
                          Container(
                            width: 1,
                            height: 36,
                            color: Colors.white12,
                          ),
                          const StatItem(value: '4.9★', label: 'Note moy.'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Menu items
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  MenuSection(
                    title: 'Mon compte',
                    items: [
                      MenuItem(
                        icon: Icons.receipt_long_outlined,
                        label: 'Historique de commandes',
                        color: const Color(0xFFFF6B35),
                        onTap: () => Navigator.pushNamed(context, '/order-history'),
                      ),
                      MenuItem(
                        icon: Icons.location_on_outlined,
                        label: 'Mes adresses',
                        color: const Color(0xFF3B82F6),
                        onTap: () => Navigator.pushNamed(context, '/addresses'),
                      ),
                      MenuItem(
                        icon: Icons.credit_card_outlined,
                        label: 'Modes de paiement',
                        color: const Color(0xFF10B981),
                        onTap: () => Navigator.pushNamed(context, '/payments'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  MenuSection(
                    title: 'Application',
                    items: [
                      MenuItem(
                        icon: Icons.notifications_outlined,
                        label: 'Notifications',
                        color: const Color(0xFF8B5CF6),
                        onTap: () => Navigator.pushNamed(context, '/notifications'),
                      ),
                      MenuItem(
                        icon: Icons.card_giftcard_outlined,
                        label: 'Parrainage & réductions',
                        color: const Color(0xFFF59E0B),
                        onTap: () => Navigator.pushNamed(context, '/referral'),
                      ),
                      MenuItem(
                        icon: Icons.help_outline,
                        label: 'Aide & support',
                        color: const Color(0xFF6B7280),
                        onTap: () => Navigator.pushNamed(context, '/support'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Déconnexion
                  GestureDetector(
                    onTap: () => _confirmLogout(context, auth),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Color.fromRGBO(0, 0, 0, 0.04),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.logout,
                                color: Colors.red.shade400, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Se déconnecter',
                            style: TextStyle(
                              color: Colors.red.shade500,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _initials(String nom) {
    final parts = nom.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return nom.isNotEmpty ? nom[0].toUpperCase() : 'U';
  }

  void _confirmLogout(BuildContext context, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Se déconnecter ?'),
        content: const Text('Vous devrez vous reconnecter avec votre numéro.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler',
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              await auth.logout();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                    context, '/login', (_) => false);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Déconnecter'),
          ),
        ],
      ),
    );
  }
}

