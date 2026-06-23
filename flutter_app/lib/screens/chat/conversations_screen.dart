import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/conversations_provider.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ConversationsProvider>().loadConversations();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ConversationsProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Discussions',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: const Color(0xFF075E54),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search),
            tooltip: 'Rechercher',
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.more_vert),
            tooltip: 'Options',
          ),
        ],
      ),
      body: prov.loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF25D366)),
            )
          : prov.error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      prov.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFB91C1C)),
                    ),
                  ),
                )
              : prov.items.isEmpty
                  ? const _EmptyConversations()
                  : RefreshIndicator(
                      color: const Color(0xFF25D366),
                      onRefresh: prov.loadConversations,
                      child: ListView.separated(
                        padding: const EdgeInsets.only(top: 4),
                        itemCount: prov.items.length,
                        separatorBuilder: (_, __) => const Divider(
                          height: 1,
                          indent: 82,
                          endIndent: 16,
                          color: Color(0xFFE5E7EB),
                        ),
                        itemBuilder: (context, index) {
                          final item = prov.items[index];
                          final last = item.lastMessage;
                          final title = _conversationTitle(item);
                          final orderLabel = _shortOrderLabel(item.id);
                          final date = last.isNotEmpty
                              ? DateTime.tryParse(
                                  (last['createdAt'] ?? '').toString(),
                                )
                              : null;

                          return _ConversationTile(
                            title: title,
                            orderLabel: orderLabel,
                            message: _conversationSubtitle(item),
                            time: date != null ? _formatConversationTime(date) : '',
                            unreadCount: item.unreadCount,
                            status: _statusLabel(item),
                            onTap: () async {
                              await Navigator.pushNamed(
                                context,
                                '/chat',
                                arguments: {
                                  'commandeId': item.id,
                                  'contactName': title,
                                },
                              );
                              if (mounted) {
                                context
                                    .read<ConversationsProvider>()
                                    .loadConversations();
                              }
                            },
                          );
                        },
                      ),
                    ),
    );
  }

  String _conversationTitle(ConversationItem item) {
    final livreur = item.raw['livreur'];
    if (livreur is Map && livreur['nom'] != null) {
      return livreur['nom'].toString();
    }

    final client = item.raw['client'];
    if (client is Map && client['nom'] != null) {
      return client['nom'].toString();
    }

    return 'Support livraison';
  }

  String _conversationSubtitle(ConversationItem item) {
    final last = item.lastMessage;
    if (last.isEmpty) return 'Aucun message';

    final senderRole = (last['senderRole'] ?? '').toString();
    final prefix = senderRole == 'client' ? 'Client: ' : 'Livreur: ';
    return '$prefix${(last['text'] ?? '').toString()}';
  }

  String _statusLabel(ConversationItem item) {
    final status = (item.raw['statut'] ?? '').toString();
    switch (status) {
      case 'en_attente':
        return 'En attente';
      case 'confirme':
        return 'Confirmee';
      case 'assigne':
        return 'Livreur assigne';
      case 'en_route':
        return 'En route';
      case 'livre':
        return 'Livree';
      case 'annule':
        return 'Annulee';
      default:
        return 'Commande';
    }
  }

  String _shortOrderLabel(String id) {
    if (id.length <= 6) return 'Commande $id';
    return 'Commande #${id.substring(id.length - 6).toUpperCase()}';
  }

  String _formatConversationTime(DateTime date) {
    final now = DateTime.now();
    if (_isSameDay(now, date)) return _formatTime(date);
    if (_isSameDay(now.subtract(const Duration(days: 1)), date)) return 'Hier';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}';
  }
}

class _ConversationTile extends StatelessWidget {
  final String title;
  final String orderLabel;
  final String message;
  final String time;
  final String status;
  final int unreadCount;
  final VoidCallback onTap;

  const _ConversationTile({
    required this.title,
    required this.orderLabel,
    required this.message,
    required this.time,
    required this.status,
    required this.unreadCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasUnread = unreadCount > 0;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            _ProfileAvatar(name: title),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xFF111827),
                            fontSize: 16,
                            fontWeight:
                                hasUnread ? FontWeight.w800 : FontWeight.w700,
                          ),
                        ),
                      ),
                      if (time.isNotEmpty)
                        Text(
                          time,
                          style: TextStyle(
                            color: hasUnread
                                ? const Color(0xFF25D366)
                                : const Color(0xFF667781),
                            fontSize: 12,
                            fontWeight:
                                hasUnread ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: hasUnread
                                ? const Color(0xFF111827)
                                : const Color(0xFF667781),
                            fontSize: 13,
                            fontWeight:
                                hasUnread ? FontWeight.w700 : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (hasUnread)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          constraints: const BoxConstraints(
                            minWidth: 22,
                            minHeight: 22,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Color(0xFF25D366),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            unreadCount > 9 ? '9+' : unreadCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      _StatusChip(label: status),
                      _OrderChip(label: orderLabel),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  final String name;

  const _ProfileAvatar({required this.name});

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: const Color(0xFF128C7E),
          child: Text(
            initials.isEmpty ? 'GX' : initials,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
        ),
        Positioned(
          right: -1,
          bottom: 1,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: const Color(0xFF25D366),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;

  const _StatusChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF128C7E),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _OrderChip extends StatelessWidget {
  final String label;

  const _OrderChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFFF6B35),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyConversations extends StatelessWidget {
  const _EmptyConversations();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Aucune discussion',
        style: TextStyle(
          color: Color(0xFF667781),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

String _formatTime(DateTime date) {
  return '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}
