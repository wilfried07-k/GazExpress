// lib/screens/payment/payment_screen.dart
//
// Gère les 3 modes :
//   1. MTN MoMo  → polling du statut (l'utilisateur confirme sur son téléphone)
//   2. Orange Money → WebView intégré (redirected vers page Orange)
//   3. Cash → confirmation directe

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../widgets/payment_components.dart';
import '../tracking/tracking_screen.dart';

class PaymentScreen extends StatefulWidget {
  final String commandeId;
  final double montant;
  final String modePaiement;

  const PaymentScreen({
    super.key,
    required this.commandeId,
    required this.montant,
    required this.modePaiement,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const _storage = FlutterSecureStorage();
  static const String _baseUrl = 'http://localhost:3000/api';

  bool _loading = true;
  bool _success = false;
  String _message = 'Initialisation du paiement...';
  String? _orangePaymentUrl;
  Timer? _pollingTimer;
  int _pollingCount = 0;

  @override
  void initState() {
    super.initState();
    _initierPaiement();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  // ────────────────────────────────────────────────
  // Initier le paiement côté backend
  // ────────────────────────────────────────────────
  Future<void> _initierPaiement() async {
    setState(() {
      _loading = true;
      _message = 'Connexion au service de paiement...';
    });

    try {
      final token = await _storage.read(key: 'auth_token');
      final res = await http.post(
        Uri.parse('$_baseUrl/paiements/initier'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'commandeId': widget.commandeId,
          'modePaiement': widget.modePaiement,
        }),
      );

      final data = jsonDecode(res.body);
      if (!data['success']) throw Exception(data['message']);

      if (widget.modePaiement == 'mtn_momo') {
        setState(() {
          _loading = false;
          _message = '📱 Vérifiez votre téléphone MTN MoMo et confirmez le paiement de ${_formatMontant(widget.montant)} FCFA.';
        });
        _demarrerPolling();
      } else if (widget.modePaiement == 'orange_money') {
        setState(() {
          _loading = false;
          _orangePaymentUrl = data['paymentUrl'];
          _message = 'Chargement de la page Orange Money...';
        });
        _demarrerPolling();
      } else if (widget.modePaiement == 'cash') {
        setState(() {
          _loading = false;
          _success = true;
          _message = '💵 Paiement cash à la livraison. Préparez ${_formatMontant(widget.montant)} FCFA.';
        });
        Future.delayed(const Duration(seconds: 2), _naviguerVersTracking);
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _message = 'Erreur: ${e.toString()}';
      });
    }
  }

  // ────────────────────────────────────────────────
  // Polling statut paiement (MTN + Orange)
  // Toutes les 8 secondes, max 15 tentatives (2 min)
  // ────────────────────────────────────────────────
  void _demarrerPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      _pollingCount++;
      if (_pollingCount > 15) {
        _pollingTimer?.cancel();
        if (mounted) {
          setState(() => _message = '⏱ Délai dépassé. Vérifiez votre solde et réessayez.');
        }
        return;
      }

      try {
        final statut = await _verifierStatut();
        if (statut == 'paye') {
          _pollingTimer?.cancel();
          if (mounted) {
            setState(() {
              _success = true;
              _message = '✅ Paiement confirmé !';
            });
            Future.delayed(const Duration(seconds: 1), _naviguerVersTracking);
          }
        } else if (statut == 'echoue') {
          _pollingTimer?.cancel();
          if (mounted) {
            setState(() => _message = '❌ Paiement refusé. Vérifiez votre solde et réessayez.');
          }
        }
      } catch (_) {}
    });
  }

  Future<String> _verifierStatut() async {
    final token = await _storage.read(key: 'auth_token');
    final res = await http.get(
      Uri.parse('$_baseUrl/paiements/statut/${widget.commandeId}'),
      headers: {'Authorization': 'Bearer $token'},
    );
    final data = jsonDecode(res.body);
    return data['statutPaiement'] ?? 'en_attente';
  }

  void _naviguerVersTracking() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => TrackingScreen(commandeId: widget.commandeId),
      ),
    );
  }

  String _formatMontant(double m) =>
      m.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]} ');

  // ────────────────────────────────────────────────
  // UI
  // ────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    // Orange Money : afficher la WebView
    if (_orangePaymentUrl != null && !_success) {
      return _OrangeMoneyWebView(
        url: _orangePaymentUrl!,
        onSuccess: () {
          setState(() {
            _orangePaymentUrl = null;
            _success = true;
            _message = '✅ Paiement Orange Money confirmé !';
          });
          Future.delayed(const Duration(seconds: 1), _naviguerVersTracking);
        },
        onCancel: () => Navigator.pop(context),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_titreMode()),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icône animée
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: _loading
                    ? const PaymentLoader()
                    : _success
                        ? const PaymentSuccess()
                        : PaymentWaiting(icon: widget.modePaiement == 'mtn_momo' ? '📱' : '⏳'),
              ),
              const SizedBox(height: 32),
              Text(
                _message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: _success ? Colors.green.shade700 : Colors.grey.shade700,
                  height: 1.5,
                ),
              ),

              if (!_loading && !_success && widget.modePaiement == 'mtn_momo') ...[
                const SizedBox(height: 40),
                PollingIndicator(count: _pollingCount),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _initierPaiement,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Renvoyer la demande'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFF6B35),
                    side: const BorderSide(color: Color(0xFFFF6B35)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ],

              if (!_loading && !_success) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler et choisir un autre mode'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _titreMode() {
    switch (widget.modePaiement) {
      case 'mtn_momo': return 'MTN Mobile Money';
      case 'orange_money': return 'Orange Money';
      default: return 'Paiement Cash';
    }
  }

}

// ────────────────────────────────────────────────
// WebView Orange Money
// flutter pub add webview_flutter
// ────────────────────────────────────────────────
class _OrangeMoneyWebView extends StatefulWidget {
  final String url;
  final VoidCallback onSuccess;
  final VoidCallback onCancel;

  const _OrangeMoneyWebView({
    required this.url,
    required this.onSuccess,
    required this.onCancel,
  });

  @override
  State<_OrangeMoneyWebView> createState() => _OrangeMoneyWebViewState();
}

class _OrangeMoneyWebViewState extends State<_OrangeMoneyWebView> {
  late final WebViewController _controller;
  bool _pageLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) => setState(() => _pageLoading = true),
        onPageFinished: (_) => setState(() => _pageLoading = false),
        onNavigationRequest: (request) {
          // Intercepter le deep link de retour (return_url)
          if (request.url.startsWith('gazexpress://paiement/succes')) {
            widget.onSuccess();
            return NavigationDecision.prevent;
          }
          if (request.url.startsWith('gazexpress://paiement/annule')) {
            widget.onCancel();
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paiement Orange Money'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onCancel,
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_pageLoading)
            const Center(
              child: CircularProgressIndicator(color: Colors.orange),
            ),
        ],
      ),
    );
  }
}
