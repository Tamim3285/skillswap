import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../models/chat.dart';
import '../../services/db_service.dart';
import '../../widgets/common.dart';
import '../chat_screen.dart';

class ChatsTab extends StatefulWidget {
  final AppUser me;
  const ChatsTab({super.key, required this.me});

  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  late final _chats = DbService.instance.chatsFor(widget.me.uid);

  String _time(DateTime t) {
    final now = DateTime.now();
    if (t.year == now.year && t.month == now.month && t.day == now.day) {
      return DateFormat.jm().format(t);
    }
    return DateFormat.MMMd().format(t);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: StreamBuilder<List<ChatThread>>(
        stream: _chats,
        builder: (context, snap) {
          if (snap.hasError) return ErrorText(snap.error);
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final chats = snap.data!;
          if (chats.isEmpty) {
            return const EmptyState(
              icon: Icons.chat_bubble_outline,
              title: 'No conversations yet',
              message:
                  'A chat opens automatically when an exchange request is accepted.',
            );
          }
          return ResponsiveCenter(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: chats.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final c = chats[i];
                final otherId = c.otherId(widget.me.uid);
                final otherName = c.otherName(widget.me.uid);
                final prefix = c.lastSenderId == widget.me.uid ? 'You: ' : '';
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    leading: UserAvatar(name: otherName, seed: otherId),
                    title: Text(otherName,
                        style: Theme.of(context).textTheme.titleMedium),
                    subtitle: Text('$prefix${c.lastMessage}',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Text(_time(c.updatedAt),
                        style: Theme.of(context).textTheme.bodySmall),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        me: widget.me,
                        chatId: c.id,
                        otherName: otherName,
                        otherId: otherId,
                      ),
                    )),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
