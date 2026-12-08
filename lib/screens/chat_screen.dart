import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/app_user.dart';
import '../models/chat.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Real-time chat between two learning partners (Cloud Firestore).
class ChatScreen extends StatefulWidget {
  final AppUser me;
  final String chatId;
  final String otherName;
  final String otherId;

  const ChatScreen({
    super.key,
    required this.me,
    required this.chatId,
    required this.otherName,
    required this.otherId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  late final _messages = DbService.instance.messages(widget.chatId);

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    _focus.requestFocus();
    try {
      await DbService.instance.sendMessage(
        chatId: widget.chatId,
        senderId: widget.me.uid,
        text: text,
      );
    } catch (e) {
      if (mounted) {
        _input.text = text;
        showSnack(context, 'Message not sent: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            UserAvatar(name: widget.otherName, seed: widget.otherId, radius: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(widget.otherName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 820,
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<ChatMessage>>(
                  stream: _messages,
                  builder: (context, snap) {
                    if (snap.hasError) return ErrorText(snap.error);
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final msgs = snap.data!; // newest first
                    if (msgs.isEmpty) {
                      return const EmptyState(
                        icon: Icons.waving_hand_outlined,
                        title: 'Say hi!',
                        message: 'Plan when and where to meet for your exchange.',
                      );
                    }
                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 16),
                      itemCount: msgs.length,
                      itemBuilder: (context, i) {
                        final m = msgs[i];
                        final older = i + 1 < msgs.length ? msgs[i + 1] : null;
                        final showDay = older == null ||
                            !_sameDay(older.createdAt, m.createdAt);
                        return Column(
                          children: [
                            if (showDay) _DayLabel(m.createdAt),
                            _Bubble(
                              message: m,
                              mine: m.senderId == widget.me.uid,
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              _Composer(
                controller: _input,
                focusNode: _focus,
                onSend: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DayLabel extends StatelessWidget {
  final DateTime date;
  const _DayLabel(this.date);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        DateFormat.yMMMEd().format(date),
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  const _Bubble({required this.message, required this.mine});

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width * 0.72;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth.clamp(200, 520)),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: mine ? AppColors.purple : Colors.white,
          border: mine ? null : Border.all(color: AppColors.lavender),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            SelectableText(
              message.text,
              style: TextStyle(
                color: mine ? Colors.white : AppColors.navy,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              DateFormat.jm().format(message.createdAt),
              style: TextStyle(
                fontSize: 11,
                color: mine ? Colors.white70 : AppColors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;

  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(hintText: 'Type a message...'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: AppColors.purple,
              fixedSize: const Size(50, 50),
            ),
            onPressed: onSend,
            icon: const Icon(Icons.send_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
