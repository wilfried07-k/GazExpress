import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';

class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final addresses = user?.adresses ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes adresses'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: addresses.isEmpty
                  ? const Center(
                      child: Text('Aucune adresse enregistrée.'),
                    )
                  : ListView.separated(
                      itemCount: addresses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final address = addresses[index];
                        return Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            title: Text(address.libelle),
                            subtitle: Text(address.adresse),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _showAddressForm(context, auth, address);
                                } else if (value == 'delete') {
                                  _confirmDelete(context, auth, address);
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Modifier'),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Supprimer'),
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
              onPressed: () => _showAddressForm(context, auth, null),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Ajouter une adresse'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, AuthProvider auth, Address address) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer l’adresse'),
        content: const Text('Voulez-vous vraiment supprimer cette adresse ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await auth.supprimerAdresse(address.id);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showAddressForm(BuildContext context, AuthProvider auth, Address? address) {
    final labelController = TextEditingController(text: address?.libelle ?? '');
    final adresseController = TextEditingController(text: address?.adresse ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(address == null ? 'Nouvelle adresse' : 'Modifier l’adresse'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelController,
              decoration: const InputDecoration(labelText: 'Libellé'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: adresseController,
              decoration: const InputDecoration(labelText: 'Adresse complète'),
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
              final libelle = labelController.text.trim();
              final adresse = adresseController.text.trim();
              if (libelle.isEmpty || adresse.isEmpty) return;

              Navigator.pop(context);
              if (address == null) {
                await auth.ajouterAdresse({
                  'libelle': libelle,
                  'adresse': adresse,
                  'coordonnees': {'lat': 0.0, 'lng': 0.0},
                });
              } else {
                await auth.modifierAdresse(address.id, {
                  'libelle': libelle,
                  'adresse': adresse,
                  'coordonnees': {'lat': address.latitude, 'lng': address.longitude},
                });
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }
}
