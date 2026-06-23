import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late bool pushEnabled;
  late bool smsEnabled;
  late bool emailEnabled;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    pushEnabled = user?.notifications.push ?? true;
    smsEnabled = user?.notifications.sms ?? true;
    emailEnabled = user?.notifications.email ?? true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Notifications push'),
              value: pushEnabled,
              onChanged: (value) => setState(() => pushEnabled = value),
            ),
            SwitchListTile(
              title: const Text('SMS'),
              value: smsEnabled,
              onChanged: (value) => setState(() => smsEnabled = value),
            ),
            SwitchListTile(
              title: const Text('Email'),
              value: emailEnabled,
              onChanged: (value) => setState(() => emailEnabled = value),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () async {
                final auth = context.read<AuthProvider>();
                await auth.updateNotificationPreferences(
                  NotificationPreferences(
                    push: pushEnabled,
                    sms: smsEnabled,
                    email: emailEnabled,
                  ),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Préférences enregistrées')),
                  );
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
