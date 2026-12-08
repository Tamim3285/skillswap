import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/app_user.dart';
import '../../models/swap_request.dart';
import '../../services/db_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../chat_screen.dart';

/// Send, accept, reject and complete exchange requests.
class RequestsTab extends StatefulWidget {
  final AppUser me;
  final VoidCallback onOpenChats;
  const RequestsTab({super.key, required this.me, required this.onOpenChats});

  @override
  State<RequestsTab> createState() => _RequestsTabState();
}

class _RequestsTabState extends State<RequestsTab> {
  late final _incoming = DbService.instance.incomingRequests(widget.me.uid);
  late final _outgoing = DbService.instance.outgoingRequests(widget.me.uid);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Exchange requests'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Received'), Tab(text: 'Sent')],
          ),
        ),
        body: TabBarView(
          children: [
            _RequestList(
              me: widget.me,
              stream: _incoming,
              incoming: true,
            ),
            _RequestList(
              me: widget.me,
              stream: _outgoing,
              incoming: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestList extends StatelessWidget {
  final AppUser me;
  final Stream<List<SwapRequest>> stream;
  final bool incoming;

  const _RequestList({
    required this.me,
    required this.stream,
    required this.incoming,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SwapRequest>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) return ErrorText(snap.error);
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final requests = snap.data!;
        if (requests.isEmpty) {
          return EmptyState(
            icon: incoming ? Icons.inbox_outlined : Icons.outbox_outlined,
            title: incoming ? 'No requests yet' : 'You haven\'t sent any requests',
            message: incoming
                ? 'When someone wants to swap skills with you, it shows up here.'
                : 'Find a match and tap "Request exchange".',
          );
        }
        return ResponsiveCenter(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) =>
                RequestCard(
                    key: ValueKey(requests[i].id),
                    me: me,
                    request: requests[i]),
          ),
        );
      },
    );
  }
}

class RequestCard extends StatefulWidget {
  final AppUser me;
  final SwapRequest request;
  const RequestCard({super.key, required this.me, required this.request});

  @override
  State<RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<RequestCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showSnack(context, done);
    } catch (e) {
      if (mounted) showSnack(context, 'Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openChat() {
    final r = widget.request;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ChatScreen(
        me: widget.me,
        chatId: DbService.chatIdFor(r.fromId, r.toId),
        otherName: r.otherName(widget.me.uid),
        otherId: r.otherId(widget.me.uid),
      ),
    ));
  }

  Future<void> _confirmComplete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark as completed?'),
        content: const Text(
            'Do this once you have both finished the skill exchange.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Not yet')),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Completed')),
        ],
      ),
    );
    if (ok == true) {
      await _run(() => DbService.instance.completeRequest(widget.request),
          'Exchange marked as completed. Nice work!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final incoming = r.toId == widget.me.uid;
    final otherName = r.otherName(widget.me.uid);
    // From my point of view: what I teach and what I learn.
    final iTeach = incoming ? r.wantSkill : r.offerSkill;
    final iLearn = incoming ? r.offerSkill : r.wantSkill;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(name: otherName, seed: r.otherId(widget.me.uid)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        incoming ? 'From $otherName' : 'To $otherName',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(DateFormat.yMMMd().add_jm().format(r.createdAt),
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                StatusChip(status: r.status),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SkillChip(label: 'You teach: $iTeach', kind: SkillKind.teach),
                const Icon(Icons.swap_horiz, color: AppColors.grey),
                SkillChip(label: 'You learn: $iLearn', kind: SkillKind.learn),
              ],
            ),
            if (r.message.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('"${r.message}"',
                    style: const TextStyle(fontStyle: FontStyle.italic)),
              ),
            ],
            const SizedBox(height: 12),
            if (_busy)
              const LinearProgressIndicator()
            else
              _actions(incoming),
          ],
        ),
      ),
    );
  }

  Widget _actions(bool incoming) {
    final r = widget.request;
    final db = DbService.instance;
    final buttons = <Widget>[];

    switch (r.status) {
      case RequestStatus.pending:
        if (incoming) {
          buttons.addAll([
            OutlinedButton(
              onPressed: () =>
                  _run(() => db.rejectRequest(r), 'Request declined'),
              child: const Text('Decline'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: () => _run(() async {
                await db.acceptRequest(r);
              }, 'Accepted! A chat with ${r.fromName} is ready.'),
              child: const Text('Accept'),
            ),
          ]);
        } else {
          buttons.add(TextButton(
            onPressed: () =>
                _run(() => db.cancelRequest(r), 'Request withdrawn'),
            child: const Text('Withdraw request'),
          ));
        }
      case RequestStatus.accepted:
        buttons.addAll([
          OutlinedButton(
            onPressed: _confirmComplete,
            child: const Text('Mark completed'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: _openChat,
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Chat'),
          ),
        ]);
      case RequestStatus.completed:
        buttons.add(TextButton.icon(
          onPressed: _openChat,
          icon: const Icon(Icons.chat_bubble_outline, size: 18),
          label: const Text('Open chat'),
        ));
      case RequestStatus.rejected:
        break;
    }

    if (buttons.isEmpty) return const SizedBox.shrink();
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      runSpacing: 8,
      children: buttons,
    );
  }
}

class StatusChip extends StatelessWidget {
  final RequestStatus status;
  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      RequestStatus.pending => ('Pending', AppColors.amber),
      RequestStatus.accepted => ('Accepted', AppColors.teal),
      RequestStatus.rejected => ('Declined', AppColors.grey),
      RequestStatus.completed => ('Completed', AppColors.purple),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(
              color: color == AppColors.amber ? const Color(0xFFB7791F) : color,
              fontWeight: FontWeight.w700,
              fontSize: 12)),
    );
  }
}
