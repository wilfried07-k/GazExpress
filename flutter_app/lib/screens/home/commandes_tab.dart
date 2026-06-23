import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/providers.dart';
import '../../widgets/order_components.dart';

class CommandesTab extends StatefulWidget {
  const CommandesTab({super.key});

  @override
  State<CommandesTab> createState() => _CommandesTabState();
}

class _CommandesTabState extends State<CommandesTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().chargerMesCommandes();
    });
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F3),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Mes commandes', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: order.loading
          ? const Center(child: CircularProgressIndicator())
          : order.commandes.isEmpty
              ? const Center(child: Text('Aucune commande pour le moment.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: order.commandes.length,
                  itemBuilder: (context, index) {
                    final commande = order.commandes[index];
                    return OrderCard(commande: commande);
                  },
                ),
    );
  }
}
