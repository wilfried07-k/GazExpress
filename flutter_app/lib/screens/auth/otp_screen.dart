import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'auth_components.dart';

class OtpScreen extends StatefulWidget {
  final String telephone;
  final String? nom;
  final bool isSignup;

  const OtpScreen({
    super.key,
    required this.telephone,
    this.nom,
    required this.isSignup,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _controllers = List.generate(6, (_) => TextEditingController());
  final _nodes = List.generate(6, (_) => FocusNode());

  String get _code => _controllers.map((c) => c.text).join();

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    for (final n in _nodes) n.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.length != 6) return;
    final ok = await context.read<AuthProvider>().verifyOtp(
          widget.telephone,
          _code,
          nom: widget.nom,
        );
    if (mounted && ok) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    }
  }

  void _onChanged(int index, String value) {
    if (value.length == 1 && index < 5) _nodes[index + 1].requestFocus();
    if (value.isEmpty && index > 0) _nodes[index - 1].requestFocus();
    if (_code.length == 6) _verify();
  }

  Future<void> _resend() async {
    await context.read<AuthProvider>().sendOtp(
          widget.telephone,
          nom: widget.isSignup ? widget.nom : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthPageShell(
      title: widget.isSignup ? 'Vérification ✉️' : 'Code de connexion 🔐',
      subtitle: 'Entrez le code OTP envoyé au\n${widget.telephone}',
      child: Column(
        children: [
          const SizedBox(height: 8),

          // ── Cases OTP ────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              6,
              (index) => _OtpBox(
                controller: _controllers[index],
                focusNode: _nodes[index],
                onChanged: (value) => _onChanged(index, value),
              ),
            ),
          ),
          const SizedBox(height: 32),

          // ── Bouton valider ───────────────────────────────
          AuthPrimaryButton(
            label: widget.isSignup ? 'Valider mon compte' : 'Me connecter',
            loading: auth.loading,
            onTap: _verify,
          ),
          const SizedBox(height: 20),

          // ── Renvoyer le code ─────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Vous n\'avez pas reçu le code ? ',
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
              ),
              GestureDetector(
                onTap: auth.loading ? null : _resend,
                child: const Text(
                  'Renvoyer',
                  style: TextStyle(
                    color: Color(0xFFFF6B35),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          if (auth.error != null) AuthError(message: auth.error!),
        ],
      ),
    );
  }
}

// ── Case OTP individuelle ────────────────────────────────────
class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46,
      height: 56,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Color(0xFF1A1A2E),
        ),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: Color(0xFFFF6B35),
              width: 2,
            ),
          ),
        ),
        onChanged: onChanged,
      ),
    );
  }
}