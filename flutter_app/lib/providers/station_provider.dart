import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class StationProvider extends ChangeNotifier {
  List<StationModel> _stations = [];
  bool _loading = false;

  List<StationModel> get stations => _stations;
  bool get loading => _loading;

  Future<void> fetchStations() async {
    if (_loading) return;
    _loading = true;
    notifyListeners();

    try {
      final data = await ApiService.getStations();
      _stations = data.map((s) => StationModel.fromJson(s)).toList();
    } catch (e) {
      debugPrint('[Stations] fetch error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
