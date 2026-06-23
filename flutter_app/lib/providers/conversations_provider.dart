import 'package:flutter/foundation.dart';
import '../services/api_service.dart';

class ConversationItem {
  final String id;
  final Map<String, dynamic> lastMessage;
  final Map<String, dynamic> raw;
  final int unreadCount;

  ConversationItem({
    required this.id,
    required this.lastMessage,
    required this.raw,
    required this.unreadCount,
  });
}

class ConversationsProvider extends ChangeNotifier {
  bool _loading = false;
  String? _error;
  List<ConversationItem> _items = [];

  bool get loading => _loading;
  String? get error => _error;
  List<ConversationItem> get items => _items;

  Future<void> loadConversations() async {
    _loading = true;
    notifyListeners();

    try {
      final data = await ApiService.getConversations();
      _items = data.map((c) {
        final conversation = Map<String, dynamic>.from(c as Map);
        final lastMessage = conversation['lastMessage'];

        return ConversationItem(
          id: conversation['_id']?.toString() ?? '',
          lastMessage: lastMessage is Map
              ? Map<String, dynamic>.from(lastMessage)
              : <String, dynamic>{},
          raw: conversation,
          unreadCount: (conversation['unreadCount'] ?? 0) is int
              ? conversation['unreadCount'] as int
              : int.tryParse(conversation['unreadCount'].toString()) ?? 0,
        );
      }).toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
