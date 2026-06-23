import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  static const _storage = FlutterSecureStorage();

  UserModel? _user;
  bool _loading = false;
  String? _error;

  UserModel? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  Future<bool> register({
    required String nom,
    required String email,
    required String password,
  }) async {
    _setLoading(true);

    try {
      final data = await ApiService.register(
        nom: nom,
        email: email,
        password: password,
      );

      _user = UserModel.fromJson(data['user']);
      _clearError();

      return true;
    } catch (e) {
      _setError(e.toString());

      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);

    try {
      final data = await ApiService.login(
        email: email,
        password: password,
      );

      _user = UserModel.fromJson(data['user']);
      _clearError();

      return true;
    } catch (e) {
      _setError(e.toString());

      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ────────────────────────────────────────────────
  // Envoyer OTP
  // ────────────────────────────────────────────────
  Future<bool> sendOtp(
    String telephone, {
    String? nom,
  }) async {
    _setLoading(true);

    try {
      await ApiService.sendOtp(
        telephone,
        nom: nom,
      );

      _clearError();

      return true;
    } catch (e) {
      _setError(e.toString());

      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ────────────────────────────────────────────────
  // Vérifier OTP et connecter l'utilisateur
  // ────────────────────────────────────────────────
  Future<bool> verifyOtp(
    String telephone,
    String code, {
    String? nom,
  }) async {
    _setLoading(true);

    try {
      final data = await ApiService.verifyOtp(
        telephone,
        code,
        nom: nom,
      );

      _user = UserModel.fromJson(data['user']);

      // Sauvegarder le numéro utilisateur
      await _storage.write(
        key: 'user_telephone',
        value: telephone,
      );

      _clearError();

      return true;
    } catch (e) {
      _setError(e.toString());

      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ────────────────────────────────────────────────
  // Charger le profil utilisateur
  // ────────────────────────────────────────────────
  Future<void> loadProfil() async {
    try {
      final data = await ApiService.getProfil();

      _user = UserModel.fromJson(data['user']);

      notifyListeners();
    } catch (e) {
      debugPrint('[AuthProvider] loadProfil error: $e');
    }
  }

  // ────────────────────────────────────────────────
  // Mettre à jour le profil
  // ────────────────────────────────────────────────
  Future<bool> updateProfil({
    String? nom,
    String? email,
  }) async {
    _setLoading(true);

    try {
      final data = await ApiService.updateProfil(
        nom: nom ?? '',
        email: email ?? '',
      );

      _user = UserModel.fromJson(data['user']);

      _clearError();

      return true;
    } catch (e) {
      _setError(e.toString());

      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ────────────────────────────────────────────────
  // Ajouter une adresse
  // ────────────────────────────────────────────────
  Future<bool> ajouterAdresse(
    Map<String, dynamic> adresse,
  ) async {
    try {
      final data = await ApiService.ajouterAdresse(adresse);

      if (_user != null && data['adresses'] != null) {
        final adresses = (data['adresses'] as List)
            .map((a) => Address.fromJson(a))
            .toList();

        _user = _user!.copyWith(adresses: adresses);

        notifyListeners();
      }

      return true;
    } catch (e) {
      _setError(e.toString());

      return false;
    }
  }

  Future<bool> modifierAdresse(
    String id,
    Map<String, dynamic> adresse,
  ) async {
    try {
      final data = await ApiService.modifierAdresse(id, adresse);

      if (_user != null && data['adresses'] != null) {
        final adresses = (data['adresses'] as List)
            .map((a) => Address.fromJson(a))
            .toList();

        _user = _user!.copyWith(adresses: adresses);
        notifyListeners();
      }

      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> supprimerAdresse(String id) async {
    try {
      final data = await ApiService.supprimerAdresse(id);

      if (_user != null && data['adresses'] != null) {
        final adresses = (data['adresses'] as List)
            .map((a) => Address.fromJson(a))
            .toList();

        _user = _user!.copyWith(adresses: adresses);
        notifyListeners();
      }

      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> updateNotificationPreferences(
    NotificationPreferences preferences,
  ) async {
    try {
      final data = await ApiService.updateNotificationPreferences(
        preferences.toJson(),
      );

      if (_user != null && data['user'] != null) {
        _user = UserModel.fromJson(data['user']);
        notifyListeners();
      }

      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> ajouterPaiement(
    Map<String, dynamic> payload,
  ) async {
    try {
      final data = await ApiService.ajouterPaiement(payload);

      if (_user != null && data['paymentMethods'] != null) {
        final paymentMethods = (data['paymentMethods'] as List)
            .map((p) => PaymentMethod.fromJson(p))
            .toList();

        _user = _user!.copyWith(paymentMethods: paymentMethods);
        notifyListeners();
      }

      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> definirPaiementPrincipal(String id) async {
    try {
      final data = await ApiService.definirPaiementPrincipal(id);

      if (_user != null && data['paymentMethods'] != null) {
        final paymentMethods = (data['paymentMethods'] as List)
            .map((p) => PaymentMethod.fromJson(p))
            .toList();

        _user = _user!.copyWith(paymentMethods: paymentMethods);
        notifyListeners();
      }

      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> supprimerPaiement(String id) async {
    try {
      final data = await ApiService.supprimerPaiement(id);

      if (_user != null && data['paymentMethods'] != null) {
        final paymentMethods = (data['paymentMethods'] as List)
            .map((p) => PaymentMethod.fromJson(p))
            .toList();

        _user = _user!.copyWith(paymentMethods: paymentMethods);
        notifyListeners();
      }

      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ────────────────────────────────────────────────
  // Déconnexion
  // ────────────────────────────────────────────────
  Future<void> logout() async {
    await ApiService.logout();

    _user = null;
    _error = null;

    notifyListeners();
  }

  // ────────────────────────────────────────────────
  // Helpers privés
  // ────────────────────────────────────────────────
  void _setLoading(bool value) {
    _loading = value;

    notifyListeners();
  }

  void _setError(String message) {
    _error = message.replaceAll(
      'Exception: ',
      '',
    );

    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}
