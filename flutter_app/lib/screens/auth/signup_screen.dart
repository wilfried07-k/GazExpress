import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'auth_components.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final confirmPassword = _confirmPasswordCtrl.text;

    if (name.length < 2) {
      _showMessage('Entrez votre nom complet');
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showMessage('Entrez une adresse email valide');
      return;
    }
    if (password.length < 6) {
      _showMessage('Le mot de passe doit contenir au moins 6 caractères');
      return;
    }
    if (password != confirmPassword) {
      _showMessage('La confirmation ne correspond pas au mot de passe');
      return;
    }

    final ok = await context.read<AuthProvider>().register(
          nom: name,
          email: email,
          password: password,
        );
    if (mounted && ok) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return AuthPageShell(
      title: 'Créer un compte ✨',
      subtitle: 'Rejoignez GazExpress et commandez facilement.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthInputField(
            controller: _nameCtrl,
            label: 'Nom complet',
            hint: 'Jean Dupont',
            textInputAction: TextInputAction.next,
            prefixIcon: const Icon(
              Icons.person_outline,
              color: Color(0xFFFF6B35),
              size: 20,
            ),
          ),
          const SizedBox(height: 16),
          AuthInputField(
            controller: _emailCtrl,
            label: 'Adresse email',
            hint: 'exemple@email.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            prefixIcon: const Icon(
              Icons.email_outlined,
              color: Color(0xFFFF6B35),
              size: 20,
            ),
          ),
          const SizedBox(height: 16),
          AuthInputField(
            controller: _passwordCtrl,
            label: 'Mot de passe',
            hint: '••••••••',
            obscureText: _hidePassword,
            textInputAction: TextInputAction.next,
            prefixIcon: const Icon(
              Icons.lock_outline,
              color: Color(0xFFFF6B35),
              size: 20,
            ),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: Colors.grey,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 16),
          AuthInputField(
            controller: _confirmPasswordCtrl,
            label: 'Confirmer le mot de passe',
            hint: '••••••••',
            obscureText: _hideConfirmPassword,
            onSubmitted: (_) => _continue(),
            prefixIcon: const Icon(
              Icons.verified_user_outlined,
              color: Color(0xFFFF6B35),
              size: 20,
            ),
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _hideConfirmPassword = !_hideConfirmPassword),
              icon: Icon(
                _hideConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: Colors.grey,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 28),
          AuthPrimaryButton(
            label: 'Créer mon compte',
            loading: auth.loading,
            onTap: _continue,
          ),
          const SizedBox(height: 14),
          AuthSecondaryButton(
            label: "J'ai déjà un compte",
            onTap: () => Navigator.pushReplacementNamed(context, '/signin'),
          ),
          if (auth.error != null) AuthError(message: auth.error!),
        ],
      ),
    );
  }
}