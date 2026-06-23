import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/providers.dart';
import '../../widgets/map_components.dart';

class MapTab extends StatefulWidget {
  const MapTab({super.key});

  @override
  State<MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<MapTab> {
  final mapController = MapController();
  final _searchController = TextEditingController();
  bool _satelliteView = false;

  static const _osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _satelliteTileUrl = 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StationProvider>().fetchStations();
      context.read<LocationProvider>().localiser();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocationProvider>();
    final stationProv = context.watch<StationProvider>();
    final cart = context.watch<CartProvider>();
    final lat = loc.position?.latitude ?? 3.866;
    final lng = loc.position?.longitude ?? 11.517;
    final center = LatLng(lat, lng);

    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final sidePanelWidth = constraints.maxWidth < 430
              ? constraints.maxWidth * 0.72
              : 340.0;

          return Stack(
            children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 14,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: _satelliteView ? _satelliteTileUrl : _osmTileUrl,
                userAgentPackageName: 'cm.gazexpress.app',
              ),
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: center,
                    radius: 130,
                    useRadiusInMeter: true,
                    color: const Color(0xFF4285F4).withOpacity(0.13),
                    borderColor: const Color(0xFF4285F4).withOpacity(0.22),
                    borderStrokeWidth: 1,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: center,
                    width: 54,
                    height: 54,
                    child: const CurrentLocationMarker(),
                  ),
                  ...loc.livreursProches.map(
                    (l) => Marker(
                      point: LatLng(l.latitude, l.longitude),
                      width: 82,
                      height: 78,
                      child: DeliveryMapMarker(etaMinutes: l.etaMinutes),
                    ),
                  ),
                  ...stationProv.stations
                      .where((s) => s.latitude != null && s.longitude != null)
                      .map(
                        (s) => Marker(
                          point: LatLng(s.latitude!, s.longitude!),
                          width: 58,
                          height: 58,
                          child: GestureDetector(
                            onTap: () => _showStationSheet(s),
                            child: const StationMapMarker(),
                          ),
                        ),
                      ),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GoogleMapSearchBar(
                    controller: _searchController,
                    onSubmitted: _handleSearch,
                    onCartTap: () => Navigator.pushNamed(context, '/cart'),
                    cartCount: cart.count,
                  ),
                  const SizedBox(height: 10),
                  MapFilterChips(
                    onStationsTap: _showStationsList,
                    onLivreursTap: () => context
                        .read<LocationProvider>()
                        .chargerLivreursProches(forcer: true),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 14,
            top: 150,
            child: SafeArea(
              child: MapControls(
                loading: loc.loading,
                isSatellite: _satelliteView,
                onLocate: () async {
                  await context.read<LocationProvider>().localiser();
                  final pos = context.read<LocationProvider>().position;
                  if (pos != null) {
                    mapController.move(LatLng(pos.latitude, pos.longitude), 15);
                  }
                },
                onZoomIn: () {
                  final camera = mapController.camera;
                  mapController.move(camera.center, camera.zoom + 1);
                },
                onZoomOut: () {
                  final camera = mapController.camera;
                  mapController.move(camera.center, camera.zoom - 1);
                },
                onToggleMapType: () {
                  setState(() {
                    _satelliteView = !_satelliteView;
                  });
                },
              ),
            ),
          ),
          Positioned(
            right: 14,
            top: 268,
            bottom: 18,
            width: sidePanelWidth,
            child: MapBottomPanel(
              loc: loc,
              stationCount: stationProv.stations.length,
              onStationsTap: _showStationsList,
              onRefreshTap: () => context
                  .read<LocationProvider>()
                  .chargerLivreursProches(forcer: true),
            ),
          ),
        ],
          );
        },
      ),
    );
  }

  void _handleSearch(String value) {
    final query = value.trim().toLowerCase();
    if (query.isEmpty) return;

    final knownCities = <String, LatLng>{
      'yaounde': const LatLng(3.866, 11.517),
      'yaounde ': const LatLng(3.866, 11.517),
      'douala': const LatLng(4.0511, 9.7679),
      'bafoussam': const LatLng(5.4778, 10.4176),
      'garoua': const LatLng(9.3014, 13.3977),
    };

    LatLng? match;
    for (final entry in knownCities.entries) {
      if (query.contains(entry.key.trim())) {
        match = entry.value;
        break;
      }
    }

    if (match != null) {
      mapController.move(match, 13);
      return;
    }

    final stations = context.read<StationProvider>().stations;
    for (final station in stations) {
      final haystack = '${station.nom} ${station.adresse} ${station.ville}'
          .toLowerCase();
      if (haystack.contains(query) &&
          station.latitude != null &&
          station.longitude != null) {
        mapController.move(LatLng(station.latitude!, station.longitude!), 16);
        return;
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lieu introuvable sur la carte')),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir le lien')), 
      );
    }
  }

  void _showStationSheet(dynamic station) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (station.imageUrl != null && station.imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  station.imageUrl,
                  width: double.infinity,
                  height: 160,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 160,
                    color: const Color(0xFFF5F5F5),
                    child: const Center(child: Icon(Icons.image_not_supported)),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                const StationMapMarker(compact: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        station.nom,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        station.ville,
                        style: const TextStyle(color: Color(0xFF5F6368)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(station.adresse),
            if (station.linkUrl != null && station.linkUrl.isNotEmpty) ...[
              const SizedBox(height: 18),
              InkWell(
                onTap: () => _launchUrl(station.linkUrl),
                child: Text(
                  'Voir la station en ligne',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  mapController.move(
                    LatLng(station.latitude!, station.longitude!),
                    16,
                  );
                },
                icon: const Icon(Icons.directions),
                label: const Text('Voir sur la carte'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStationsList() {
    final stations = context.read<StationProvider>().stations;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SizedBox(
        height: 440,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: stations.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (ctx, i) {
            final station = stations[i];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
              leading: station.imageUrl.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        station.imageUrl,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.local_gas_station),
                      ),
                    )
                  : const StationMapMarker(compact: true),
              title: Text(
                station.nom,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${station.adresse} - ${station.ville}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (station.linkUrl.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.open_in_new),
                      onPressed: () => _launchUrl(station.linkUrl),
                    ),
                  if (station.latitude != null)
                    IconButton(
                      icon: const Icon(Icons.near_me),
                      onPressed: () {
                        mapController.move(
                          LatLng(station.latitude!, station.longitude!),
                          16,
                        );
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
