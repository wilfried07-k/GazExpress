import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

class ApiService {
  static const String baseUrl = AppConfig.apiBaseUrl;
  static const _storage = FlutterSecureStorage();

  // ──────────────────────────────────────────
  // TOKEN
  // ──────────────────────────────────────────

  static Future<String?> _getToken() async {
    return await _storage.read(key: 'auth_token');
  }

  static Future<Map<String, String>> _headers({
    bool auth = true,
  }) async {
    final headers = {
      'Content-Type': 'application/json',
    };

    if (auth) {
      final token = await _getToken();

      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // ──────────────────────────────────────────
  // AUTH
  // ──────────────────────────────────────────

  static Future<Map<String, dynamic>> register({
    required String nom,
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: await _headers(auth: false),
      body: jsonEncode({
        'nom': nom,
        'email': email,
        'password': password,
      }),
    );

    final data = _handle(res);

    if (data['token'] != null) {
      await _storage.write(
        key: 'auth_token',
        value: data['token'],
      );
    }

    return data;
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: await _headers(auth: false),
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final data = _handle(res);

    if (data['token'] != null) {
      await _storage.write(
        key: 'auth_token',
        value: data['token'],
      );
    }

    return data;
  }

  static Future<Map<String, dynamic>> sendOtp(
    String telephone, {
    String? nom,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/send-otp'),
      headers: await _headers(auth: false),
      body: jsonEncode({
        'telephone': telephone,
        if (nom != null && nom.trim().isNotEmpty) 'nom': nom.trim(),
      }),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> verifyOtp(
    String telephone,
    String code, {
    String? nom,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/verify-otp'),
      headers: await _headers(auth: false),
      body: jsonEncode({
        'telephone': telephone,
        'code': code,
        'nom': nom,
      }),
    );

    final data = _handle(res);

    if (data['token'] != null) {
      await _storage.write(
        key: 'auth_token',
        value: data['token'],
      );
    }

    return data;
  }

  static Future<void> logout() async {
    await _storage.delete(key: 'auth_token');
  }

  // ──────────────────────────────────────────
  // PRODUITS
  // ──────────────────────────────────────────

  static Future<List<dynamic>> getProduits() async {
    final res = await http.get(
      Uri.parse('$baseUrl/produits'),
      headers: await _headers(),
    );

    final data = _handle(res);

    return data['produits'] ?? [];
  }

  // ──────────────────────────────────────────
  // LIVREURS
  // ──────────────────────────────────────────

  static Future<List<dynamic>> getLivreursProches(
    double lat,
    double lng,
  ) async {
    final res = await http.get(
      Uri.parse(
        '$baseUrl/livreurs/proches?lat=$lat&lng=$lng',
      ),
      headers: await _headers(),
    );

    final data = _handle(res);

    return data['livreurs'] ?? [];
  }

  // ──────────────────────────────────────────
  // STATIONS
  // ──────────────────────────────────────────

  static Future<List<dynamic>> getStations() async {
    final res = await http.get(
      Uri.parse('$baseUrl/stations'),
      headers: await _headers(auth: false),
    );

    final data = _handle(res);

    return data['stations'] ?? [];
  }

  // ──────────────────────────────────────────
  // COMMANDES
  // ──────────────────────────────────────────

  static Future<Map<String, dynamic>> creerCommande(
    Map<String, dynamic> payload,
  ) async {
    final res = await http.post(
      Uri.parse('$baseUrl/commandes'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );

    return _handle(res);
  }

  static Future<List<dynamic>> getMesCommandes() async {
    final res = await http.get(
      Uri.parse('$baseUrl/commandes/mes-commandes'),
      headers: await _headers(),
    );

    final data = _handle(res);

    return data['commandes'] ?? [];
  }

  static Future<List<dynamic>> getMessages(String commandeId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/messages/commande/$commandeId'),
      headers: await _headers(),
    );

    final data = _handle(res);

    return data['messages'] ?? [];
  }

  static Future<Map<String, dynamic>> sendMessage(
    String commandeId,
    String message,
  ) async {
    final res = await http.post(
      Uri.parse('$baseUrl/messages/commande/$commandeId'),
      headers: await _headers(),
      body: jsonEncode({'text': message}),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> getCommande(
    String id,
  ) async {
    final res = await http.get(
      Uri.parse('$baseUrl/commandes/$id'),
      headers: await _headers(),
    );

    return _handle(res);
  }

  static Future<List<dynamic>> getConversations() async {
    final res = await http.get(
      Uri.parse('$baseUrl/conversations'),
      headers: await _headers(),
    );

    final data = _handle(res);

    return data['conversations'] ?? [];
  }

  static Future<Map<String, dynamic>> annulerCommande(
    String id,
  ) async {
    final res = await http.patch(
      Uri.parse('$baseUrl/commandes/$id/annuler'),
      headers: await _headers(),
    );

    return _handle(res);
  }

  // ──────────────────────────────────────────
  // PROFIL
  // ──────────────────────────────────────────

  static Future<Map<String, dynamic>> getProfil() async {
    final res = await http.get(
      Uri.parse('$baseUrl/users/profil'),
      headers: await _headers(),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> updateProfil({
    required String nom,
    required String email,
  }) async {
    final res = await http.put(
      Uri.parse('$baseUrl/users/profil'),
      headers: await _headers(),
      body: jsonEncode({
        'nom': nom,
        'email': email,
      }),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> ajouterAdresse(
    Map<String, dynamic> adresse,
  ) async {
    final res = await http.post(
      Uri.parse('$baseUrl/users/adresses'),
      headers: await _headers(),
      body: jsonEncode(adresse),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> modifierAdresse(
    String id,
    Map<String, dynamic> adresse,
  ) async {
    final res = await http.put(
      Uri.parse('$baseUrl/users/adresses/$id'),
      headers: await _headers(),
      body: jsonEncode(adresse),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> supprimerAdresse(
    String id,
  ) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/users/adresses/$id'),
      headers: await _headers(),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> updateNotificationPreferences(
    Map<String, dynamic> preferences,
  ) async {
    final res = await http.put(
      Uri.parse('$baseUrl/users/notifications'),
      headers: await _headers(),
      body: jsonEncode(preferences),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> getPaiements() async {
    final res = await http.get(
      Uri.parse('$baseUrl/users/paiements'),
      headers: await _headers(),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> ajouterPaiement(
    Map<String, dynamic> payload,
  ) async {
    final res = await http.post(
      Uri.parse('$baseUrl/users/paiements'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> definirPaiementPrincipal(
    String id,
  ) async {
    final res = await http.patch(
      Uri.parse('$baseUrl/users/paiements/$id/primary'),
      headers: await _headers(),
    );

    return _handle(res);
  }

  static Future<Map<String, dynamic>> supprimerPaiement(
    String id,
  ) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/users/paiements/$id'),
      headers: await _headers(),
    );

    return _handle(res);
  }

  // ──────────────────────────────────────────
  // HELPER
  // ──────────────────────────────────────────

  static Map<String, dynamic> _handle(
    http.Response res,
  ) {
    final body = jsonDecode(
      utf8.decode(res.bodyBytes),
    );

    if (res.statusCode >= 200 &&
        res.statusCode < 300) {
      return body;
    }

    throw ApiException(
      body['message'] ?? 'Erreur serveur',
      res.statusCode,
    );
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(
    this.message,
    this.statusCode,
  );

  @override
  String toString() => message;
}
