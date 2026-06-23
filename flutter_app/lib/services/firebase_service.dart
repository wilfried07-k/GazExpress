// lib/services/firebase_service.dart
//
// Prérequis Flutter :
//   flutter pub add firebase_core firebase_messaging flutter_local_notifications
//
// Android : placer google-services.json dans android/app/
// iOS     : placer GoogleService-Info.plist dans ios/Runner/
//           + activer Push Notifications capability dans Xcode

import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

// Handler pour les messages reçus en arrière-plan (top-level function obligatoire)
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('[FCM Background] ${message.notification?.title}: ${message.notification?.body}');
}

class FirebaseService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  static const _storage = FlutterSecureStorage();

  // Canal Android pour les notifications de livraison
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'gazexpress_livraison',
    'Livraisons GazExpress',
    description: 'Notifications de suivi de vos commandes de gaz',
    importance: Importance.max,
    playSound: true,
  );

  // Callback navigation (ex: ouvrir l'écran tracking)
  static Function(Map<String, dynamic>)? onMessageTap;

  // ────────────────────────────────────────────────
  // Initialisation complète (appeler dans main() après Firebase.initializeApp)
  // ────────────────────────────────────────────────
  static Future<void> init() async {
    // Handler background
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);

    // Demander la permission (iOS + Android 13+)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    print('[FCM] Permission: ${settings.authorizationStatus}');

    // Créer le canal Android
    await _localNotif
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // Initialiser flutter_local_notifications
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _localNotif.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        if (details.payload != null) {
          final data = jsonDecode(details.payload!);
          onMessageTap?.call(data);
        }
      },
    );

    // FCM Foreground : afficher via local_notifications
    FirebaseMessaging.onMessage.listen((message) {
      print('[FCM Foreground] ${message.notification?.title}');
      _showLocalNotification(message);
    });

    // Tap notification depuis background
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      print('[FCM Tap] ${message.data}');
      onMessageTap?.call(message.data);
    });

    // App ouverte depuis notification terminée
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      onMessageTap?.call(initialMessage.data);
    }

    // Enregistrer et synchroniser le token FCM
    await _syncToken();

    // Écouter les renouvellements de token
    _messaging.onTokenRefresh.listen((newToken) async {
      await _storage.write(key: 'fcm_token', value: newToken);
      await _sendTokenToServer(newToken);
    });
  }

  // ────────────────────────────────────────────────
  // Obtenir le token FCM de cet appareil
  // ────────────────────────────────────────────────
  static Future<String?> getToken() async {
    return await _messaging.getToken();
  }

  // ────────────────────────────────────────────────
  // Synchroniser le token avec le backend
  // ────────────────────────────────────────────────
  static Future<void> _syncToken() async {
    try {
      final token = await _messaging.getToken();
      if (token == null) return;

      final cached = await _storage.read(key: 'fcm_token');
      if (token != cached) {
        await _storage.write(key: 'fcm_token', value: token);
        await _sendTokenToServer(token);
      }
    } catch (e) {
      print('[FCM] Erreur sync token: $e');
    }
  }

  static Future<void> _sendTokenToServer(String fcmToken) async {
    try {
      final authToken = await _storage.read(key: 'auth_token');
      final telephone = await _storage.read(key: 'user_telephone');
      if (authToken == null || telephone == null) return;

      await http.post(
        Uri.parse('http://localhost:3000/api/auth/refresh-fcm'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({'telephone': telephone, 'fcmToken': fcmToken}),
      );
      print('[FCM] Token synchronisé avec le serveur');
    } catch (e) {
      print('[FCM] Erreur envoi token: $e');
    }
  }

  // ────────────────────────────────────────────────
  // Afficher une notification locale (foreground)
  // ────────────────────────────────────────────────
  static Future<void> _showLocalNotification(RemoteMessage message) async {
    final notif = message.notification;
    if (notif == null) return;

    await _localNotif.show(
      id: notif.hashCode,
      title: notif.title,
      body: notif.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: const Color(0xFFFF6B35),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }
}

