import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';

class PaymentMethodsScreen extends StatelessWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final methods = auth.user?.paymentMethods ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modes de paiement'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: methods.isEmpty
                  ? const Center(child: Text('Aucun mode de paiement enregistré.'))
                  : ListView.separated(
                      itemCount: methods.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final method = methods[index];
                        return Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            title: Text(method.label),
                            subtitle: Text(method.details),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (method.primary)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'Principal',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'primary') {
                                      auth.definirPaiementPrincipal(method.id);
                                    } else if (value == 'delete') {
                                      _confirmDelete(context, auth, method);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'primary',
                                      child: Text('Définir principal'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Supprimer'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => _showAddMethodDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter un moyen de paiement'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    AuthProvider auth,
    PaymentMethod method,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer le moyen de paiement'),
        content: const Text('Voulez-vous vraiment supprimer ce moyen de paiement ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await auth.supprimerPaiement(method.id);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showAddMethodDialog(BuildContext context) {
    final providerController = TextEditingController();
    final labelController = TextEditingController();
    final detailsController = TextEditingController();
    bool isPrimary = false;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Ajouter un moyen de paiement'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: providerController,
                decoration: const InputDecoration(labelText: 'Fournisseur'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: labelController,
                decoration: const InputDecoration(labelText: 'Libellé'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: detailsController,
                decoration: const InputDecoration(labelText: 'Détails'),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                title: const Text('Définir comme principal'),
                value: isPrimary,
                onChanged: (value) => setState(() => isPrimary = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final provider = providerController.text.trim();
                final label = labelController.text.trim();
                final details = detailsController.text.trim();
                if (provider.isEmpty || label.isEmpty) return;

                Navigator.pop(context);
                await context.read<AuthProvider>().ajouterPaiement({
                  'provider': provider,
                  'label': label,
                  'details': details,
                  'isPrimary': isPrimary,
                });
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }
}
