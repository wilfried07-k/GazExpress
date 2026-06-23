import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class LocationProvider extends ChangeNotifier {
  Position? _position;
  List<LivreurModel> _livreursProches = [];
  bool _loading = false;
  StreamSubscription<Position>? _stream;

  // ── Anti-spam : ne recharger les livreurs que si on a bougé de 100m
  DateTime? _dernierChargement;
  static const _intervalMinutes = 2; // min entre 2 appels API

  Position? get position => _position;
  List<LivreurModel> get livreursProches => _livreursProches;
  bool get loading => _loading;

  Future<void> localiser() async {
    // Éviter les appels multiples simultanés
    if (_loading) return;

    _loading = true;
    notifyListeners();

    try {
      if (!await _permission()) return;

      _position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      await chargerLivreursProches();
    } catch (e) {
      debugPrint('[Location] $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> chargerLivreursProches({bool forcer = false}) async {
    if (_position == null) return;

    // Throttle : ne pas rappeler l'API si appelé il y a moins de 2 minutes
    final maintenant = DateTime.now();
    if (!forcer && _dernierChargement != null) {
      final diff = maintenant.difference(_dernierChargement!).inMinutes;
      if (diff < _intervalMinutes) {
        debugPrint('[Location] Throttle livreurs — dernier appel il y a ${diff}min');
        return;
      }
    }

    try {
      final data = await ApiService.getLivreursProches(
        _position!.latitude,
        _position!.longitude,
      );
      _livreursProches = data.map((l) => LivreurModel.fromJson(l)).toList();
      _dernierChargement = maintenant;
      notifyListeners();
    } catch (e) {
      debugPrint('[Location] getLivreurs: $e');
    }
  }

  // Démarrer le suivi GPS continu (pendant une livraison)
  void demarrerSuivi() {
    _stream?.cancel();
    _stream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 50, // mise à jour tous les 50m seulement
      ),
    ).listen((pos) {
      _position = pos;
      notifyListeners();
    });
  }

  void arreterSuivi() {
    _stream?.cancel();
    _stream = null;
  }

  Future<bool> _permission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
      return false;
    }
    return perm != LocationPermission.denied;
  }

  @override
  void dispose() {
    arreterSuivi();
    super.dispose();
  }
}