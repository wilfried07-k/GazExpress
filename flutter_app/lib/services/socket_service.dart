import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

class SocketService {
  static const String serverUrl = AppConfig.socketServerUrl;
  static const _storage = FlutterSecureStorage();

  io.Socket? _socket;

  Function(Map<String, dynamic>)? onStatutChange;
  Function(Map<String, dynamic>)? onPositionLivreur;
  Function(Map<String, dynamic>)? onCommandeAssignee;
  Function(Map<String, dynamic>)? onChatMessage;

  Future<void> connect() async {
    final token = await _storage.read(key: 'auth_token');
    if (token == null) return;

    _socket = io.io(serverUrl, {
      'transports': ['websocket'],
      'autoConnect': false,
      'auth': {'token': token},
    });

    _socket!.connect();

    _socket!.on('connect', (_) {
      print('[Socket] Connecté : ${_socket!.id}');
    });

    _socket!.on('commande:statut', (data) {
      onStatutChange?.call(Map<String, dynamic>.from(data));
    });

    _socket!.on('livreur:position', (data) {
      onPositionLivreur?.call(Map<String, dynamic>.from(data));
    });

    _socket!.on('commande:assignee', (data) {
      onCommandeAssignee?.call(Map<String, dynamic>.from(data));
    });

    _socket!.on('conversation:message', (data) {
      onChatMessage?.call(Map<String, dynamic>.from(data));
    });

    _socket!.on('disconnect', (_) {
      print('[Socket] Déconnecté');
    });

    _socket!.on('error', (e) {
      print('[Socket] Erreur: $e');
    });
  }

  void suivreCommande(String commandeId) {
    _socket?.emit('rejoindre:commande', {'commandeId': commandeId});
  }

  void joinConversation(String commandeId) {
    _socket?.emit('join:conversation', {'commandeId': commandeId});
  }

  void sendChatMessage(String commandeId, String message) {
    _socket?.emit('conversation:message', {
      'commandeId': commandeId,
      'message': message,
    });
  }

  void disconnect() {
    _socket?.disconnect();
    _socket = null;
  }

  bool get isConnected => _socket?.connected ?? false;
}
