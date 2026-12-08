import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/chat.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class UserDetailScreen extends StatelessWidget {
  final AppUser me;
  final AppUser user;

  const UserDetailScreen({super.key, required this.me, required this.user});

  @override
  Widget build(BuildContext context) {
    final myLearn = me.learnSkills.map(normalizeSkill).toSet();
    final myTeach = me.teachSkills.map(normalizeSkill).toSet();
    final chatId = DbService.chatIdFor(me.uid, user.uid);

    return Scaffold(
      appBar: AppBar(title: const Text('Student profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: ResponsiveCenter(
          maxWidth: 640,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      UserAvatar(name: user.name, seed: user.uid, radius: 42),
                      const SizedBox(height: 12),
                      Text(user.name,
                          style: Theme.of(context).textTheme.titleLarge),
                      if (user.department.isNotEmpty)
                        Text(user.department),
                      if (user.bio.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(user.bio, textAlign: TextAlign.center),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkillWrap(
                        title: 'CAN TEACH',
                        skills: user.teachSkills,
                        kind: SkillKind.teach,
                        highlight: myLearn,
                      ),
                      const SizedBox(height: 18),
                      SkillWrap(
                        title: 'WANTS TO LEARN',
                        skills: user.learnSkills,
                        kind: SkillKind.learn,
                        highlight: myTeach,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Filled-in skills match your profile.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                icon: const Icon(Icons.swap_horiz_rounded),
                label: const Text('REQUEST EXCHANGE'),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => RequestSheet(me: me, user: user),
                ),
              ),
              const SizedBox(height: 10),
              StreamBuilder<ChatThread?>(
                stream: DbService.instance.chatStream(chatId),
                builder: (context, snap) {
                  // Chats open once an exchange is accepted. Reading a chat we
                  // are not part of yet is denied by the rules, so an error
                  // simply means "no chat yet".
                  if (snap.hasError || snap.data == null) {
                    return const SizedBox.shrink();
                  }
                  return OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('OPEN CHAT'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          me: me,
                          chatId: chatId,
                          otherName: user.name,
                          otherId: user.uid,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet: choose what you offer, what you want, and add a note.
class RequestSheet extends StatefulWidget {
  final AppUser me;
  final AppUser user;
  const RequestSheet({super.key, required this.me, required this.user});

  @override
  State<RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends State<RequestSheet> {
  final _message = TextEditingController();
  String? _offer;
  String? _want;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    // Pre-select the best matching skills.
    final theyWant = widget.user.learnSkills.map(normalizeSkill).toSet();
    final iWant = widget.me.learnSkills.map(normalizeSkill).toSet();
    _offer = widget.me.teachSkills.firstWhere(
      (s) => theyWant.contains(normalizeSkill(s)),
      orElse: () =>
          widget.me.teachSkills.isNotEmpty ? widget.me.teachSkills.first : '',
    );
    _want = widget.user.teachSkills.firstWhere(
      (s) => iWant.contains(normalizeSkill(s)),
      orElse: () =>
          widget.user.teachSkills.isNotEmpty ? widget.user.teachSkills.first : '',
    );
    if (_offer!.isEmpty) _offer = null;
    if (_want!.isEmpty) _want = null;
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_offer == null || _want == null) {
      showSnack(context, 'Choose a skill to offer and a skill to learn.');
      return;
    }
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final sent = await DbService.instance.sendRequest(
        from: widget.me,
        to: widget.user,
        offerSkill: _offer!,
        wantSkill: _want!,
        message: _message.text,
      );
      navigator.pop();
      messenger.showSnackBar(SnackBar(
        content: Text(sent
            ? 'Request sent to ${widget.user.name}!'
            : 'You already have a pending request with ${widget.user.name}.'),
      ));
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        showSnack(context, 'Could not send request: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Request an exchange with ${widget.user.name}',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _offer,
              decoration: const InputDecoration(
                labelText: 'I will teach',
                prefixIcon: Icon(Icons.school_outlined, color: AppColors.teal),
              ),
              items: [
                for (final s in widget.me.teachSkills)
                  DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: (v) => setState(() => _offer = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _want,
              decoration: const InputDecoration(
                labelText: 'I want to learn',
                prefixIcon:
                    Icon(Icons.lightbulb_outline, color: AppColors.purple),
              ),
              items: [
                for (final s in widget.user.teachSkills)
                  DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: (v) => setState(() => _want = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _message,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Message (optional)',
                hintText: 'Hi! I\'d love to swap skills. I\'m free on weekday evenings.',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _sending ? null : _send,
              child: Text(_sending ? 'Sending...' : 'SEND REQUEST'),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
