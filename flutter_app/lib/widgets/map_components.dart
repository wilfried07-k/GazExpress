import 'package:flutter/material.dart';

class GoogleMapSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onCartTap;
  final int cartCount;

  const GoogleMapSearchBar({
    required this.controller,
    required this.onSubmitted,
    required this.onCartTap,
    required this.cartCount,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      shadowColor: Colors.black.withOpacity(0.18),
      borderRadius: BorderRadius.circular(28),
      color: Colors.white,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            const SizedBox(width: 6),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.menu),
              color: const Color(0xFF5F6368),
              tooltip: 'Menu',
            ),
            Expanded(
              child: TextField(
                controller: controller,
                onSubmitted: onSubmitted,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Rechercher ici',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  onPressed: onCartTap,
                  icon: const Icon(Icons.shopping_cart_outlined),
                  color: const Color(0xFF1A73E8),
                  tooltip: 'Panier',
                ),
                if (cartCount > 0)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEA4335),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        cartCount > 9 ? '9+' : '$cartCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}

class MapFilterChips extends StatelessWidget {
  final VoidCallback onStationsTap;
  final VoidCallback onLivreursTap;

  const MapFilterChips({
    required this.onStationsTap,
    required this.onLivreursTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _MapChip(
            icon: Icons.local_gas_station,
            label: 'Stations',
            onTap: onStationsTap,
          ),
          const SizedBox(width: 8),
          _MapChip(
            icon: Icons.delivery_dining,
            label: 'Livreurs',
            onTap: onLivreursTap,
          ),
          const SizedBox(width: 8),
          const _MapChip(
            icon: Icons.payments_outlined,
            label: 'Mobile Money',
          ),
          const SizedBox(width: 8),
          const _MapChip(
            icon: Icons.timer_outlined,
            label: 'Rapide',
          ),
        ],
      ),
    );
  }
}

class _MapChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _MapChip({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 4,
      shadowColor: Colors.black.withOpacity(0.14),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: const Color(0xFF3C4043)),
              const SizedBox(width: 7),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF3C4043),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MapControls extends StatelessWidget {
  final bool loading;
  final bool isSatellite;
  final VoidCallback onLocate;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onToggleMapType;

  const MapControls({
    required this.loading,
    required this.isSatellite,
    required this.onLocate,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onToggleMapType,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _RoundMapButton(
          icon: loading ? null : Icons.my_location,
          onTap: onLocate,
          child: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            isSatellite ? 'Satellite' : 'Standard',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF3C4043),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Material(
          color: Colors.white,
          elevation: 6,
          shadowColor: Colors.black.withOpacity(0.16),
          borderRadius: BorderRadius.circular(22),
          child: Column(
            children: [
              _RoundMapButton(icon: Icons.add, onTap: onZoomIn, flat: true),
              Container(width: 24, height: 1, color: const Color(0xFFE0E0E0)),
              _RoundMapButton(icon: Icons.remove, onTap: onZoomOut, flat: true),
              Container(width: 24, height: 1, color: const Color(0xFFE0E0E0)),
              _RoundMapButton(
                icon: isSatellite ? Icons.map : Icons.satellite_alt,
                onTap: onToggleMapType,
                flat: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoundMapButton extends StatelessWidget {
  final IconData? icon;
  final VoidCallback onTap;
  final Widget? child;
  final bool flat;

  const _RoundMapButton({
    required this.icon,
    required this.onTap,
    this.child,
    this.flat = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: child ??
            Icon(
              icon,
              color: const Color(0xFF3C4043),
              size: 22,
            ),
      ),
    );

    if (flat) {
      return InkWell(onTap: onTap, child: content);
    }

    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 6,
      shadowColor: Colors.black.withOpacity(0.16),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

class CurrentLocationMarker extends StatelessWidget {
  const CurrentLocationMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: const Color(0xFF4285F4),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.22),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
    );
  }
}

class DeliveryMapMarker extends StatelessWidget {
  final int etaMinutes;

  const DeliveryMapMarker({
    required this.etaMinutes,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.16),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            '$etaMinutes min',
            style: const TextStyle(
              color: Color(0xFF188038),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFF34A853),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.22),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Icon(
            Icons.delivery_dining,
            color: Colors.white,
            size: 20,
          ),
        ),
      ],
    );
  }
}

class StationMapMarker extends StatelessWidget {
  final bool compact;

  const StationMapMarker({
    this.compact = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final size = compact ? 38.0 : 46.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFEA4335),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: compact ? 2 : 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.22),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(
        Icons.local_gas_station,
        color: Colors.white,
        size: compact ? 18 : 22,
      ),
    );
  }
}

class MapBottomPanel extends StatelessWidget {
  final dynamic loc;
  final int stationCount;
  final VoidCallback onStationsTap;
  final VoidCallback onRefreshTap;

  const MapBottomPanel({
    required this.loc,
    required this.stationCount,
    required this.onStationsTap,
    required this.onRefreshTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final livreurs = List<dynamic>.from(loc.livreursProches as List);
    final hasLivreurs = livreurs.isNotEmpty;

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDADCE0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    hasLivreurs
                        ? '${livreurs.length} livreur(s) autour de vous'
                        : 'Aucun livreur disponible',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF202124),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onRefreshTap,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Actualiser'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '$stationCount station(s) de gaz referencee(s)',
              style: const TextStyle(
                color: Color(0xFF5F6368),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            if (hasLivreurs)
              ...livreurs.take(2).map(
                    (l) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F4EA),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.delivery_dining,
                              color: Color(0xFF188038),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.nom,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: Color(0xFF202124),
                                  ),
                                ),
                                Text(
                                  '${l.note} etoiles - ${l.vehicule}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF5F6368),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F4EA),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '${l.etaMinutes} min',
                              style: const TextStyle(
                                color: Color(0xFF188038),
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
            else
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Essayez d actualiser ou choisissez une station proche.',
                  style: TextStyle(color: Color(0xFF5F6368)),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onStationsTap,
                icon: const Icon(Icons.local_gas_station),
                label: const Text('Voir les stations de gaz'),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}
