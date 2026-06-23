import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/providers.dart';
import '../../widgets/product_card.dart';
import '../../widgets/promo_banner.dart';

class CatalogueTab extends StatelessWidget {
  const CatalogueTab({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final order = context.watch<OrderProvider>();
    final loc = context.watch<LocationProvider>();
    final nom = auth.user?.nom;
    final firstName = (nom != null && nom.isNotEmpty) ? nom.split(' ').first : '';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F3),
      floatingActionButton: Consumer<CartProvider>(builder: (context, cart, _) {
        return FloatingActionButton.extended(
          heroTag: 'cart_btn',
          onPressed: () => Navigator.pushNamed(context, '/cart'),
          backgroundColor: const Color(0xFFFF6B35),
          label: Row(children: [
            const Icon(Icons.shopping_cart_outlined),
            const SizedBox(width: 8),
            Text('${cart.count}'),
          ]),
        );
      }),
      body: CustomScrollView(
        slivers: [
          // Header orange
          SliverAppBar(
            expandedHeight: 170,
            pinned: true,
            elevation: 0,
            backgroundColor: const Color(0xFFFF6B35),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFF6B35), Color(0xFFE8521F)],
                      ),
                    ),
                  ),
                  Positioned(
                    top: -40,
                    right: -40,
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.fromRGBO(255, 255, 255, 0.07),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -20,
                    left: -20,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.fromRGBO(255, 255, 255, 0.05),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Bonjour $firstName 👋',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Que souhaitez-vous ?',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => context.read<LocationProvider>().localiser(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Color.fromRGBO(255, 255, 255, 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: loc.livreursProches.isNotEmpty
                                        ? const Color(0xFF7FFF7F)
                                        : Colors.white54,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  loc.livreursProches.isNotEmpty
                                      ? '${loc.livreursProches.length} livreur(s) proche(s)'
                                      : 'Yaoundé, Cameroun',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.keyboard_arrow_down,
                                    color: Colors.white70, size: 16),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Contenu
          if (order.loading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFFFF6B35)),
              ),
            )
          else ...[
            // Bannière promo
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: const PromoBanner(),
              ),
            ),

            // Titre catalogue
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Text(
                  'Nos bouteilles',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ),
            ),

            // Grille produits (responsive)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverLayoutBuilder(builder: (context, constraints) {
                final width = constraints.crossAxisExtent;
                int crossAxisCount;
                double childAspectRatio;
                if (width >= 1000) {
                  crossAxisCount = 4;
                  childAspectRatio = 0.9;
                } else if (width >= 700) {
                  crossAxisCount = 3;
                  childAspectRatio = 0.8;
                } else {
                  crossAxisCount = 2;
                  childAspectRatio = 0.72;
                }
                return SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: childAspectRatio,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => ProductCard(product: order.produits[i]),
                    childCount: order.produits.length,
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}

