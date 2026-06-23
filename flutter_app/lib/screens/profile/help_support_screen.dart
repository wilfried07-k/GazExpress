import 'package:flutter/material.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aide & support'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Besoin d’aide ?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Notre équipe est disponible 7j/7 pour répondre à vos questions.',
            ),
            const SizedBox(height: 24),
            const ListTile(
              title: Text('Email'),
              subtitle: Text('support@gazexpress.com'),
              leading: Icon(Icons.email_outlined),
            ),
            const ListTile(
              title: Text('Téléphone'),
              subtitle: Text('+237 6 55 32 89 53'),
              leading: Icon(Icons.phone_outlined),
            ),
            const SizedBox(height: 16),
            const Text('FAQ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            const Text('• Comment suivre ma commande ?'),
            const Text('• Comment modifier mon adresse ?'),
            const Text('• Comment contacter le support ?'),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/conversations');
              },
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Mes conversations'),
            ),
          ],
        ),
      ),
    );
  }
}
