import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';

class ChatProvider extends ChangeNotifier {
  final SocketService _socket = SocketService();

  List<MessageModel> _messages = [];
  bool _loading = false;
  String? _error;
  String? _commandeId;

  List<MessageModel> get messages => _messages;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadConversation(String commandeId) async {
    _setLoading(true);
    _commandeId = commandeId;

    try {
      final data = await ApiService.getMessages(commandeId);
      _messages = data.map((m) => MessageModel.fromJson(m)).toList();
      _error = null;
      await _connectSocket(commandeId);
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _connectSocket(String commandeId) async {
    if (_socket.isConnected) {
      _socket.joinConversation(commandeId);
      return;
    }

    await _socket.connect();
    _socket.joinConversation(commandeId);
    _socket.onChatMessage = (data) {
      final message = MessageModel.fromJson(data);
      if (message.commandeId == commandeId) {
        _messages = [..._messages, message];
        notifyListeners();
      }
    };
  }

  Future<bool> sendMessage(String commandeId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    try {
      final data = await ApiService.sendMessage(commandeId, trimmed);
      final message = MessageModel.fromJson(data['message']);
      if (!_messages.any((m) => m.id == message.id)) {
        _messages = [..._messages, message];
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _socket.disconnect();
    super.dispose();
  }
}
