import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_store.dart';
import '../models/app_user.dart';
import '../models/chat.dart';
import '../models/swap_request.dart';

/// All Supabase (Postgres) access: profiles, exchange requests and chat.
///
/// Tables (see supabase/schema.sql): profiles, requests, chats, messages.
/// Lists are live: `.stream()` uses Supabase Realtime, and row-level
/// security decides which rows each student can see.

class DbService {
  DbService._();
  static final DbService instance = DbService._();

  bool get _demo => DemoStore.enabled;
  DemoStore get _mem => DemoStore.instance;

  SupabaseClient get _db => Supabase.instance.client;

  // ---------------------------------------------------------------- users

  Stream<AppUser?> userStream(String uid) => _demo
      ? _mem.watch(() => _mem.users[uid])
      : _db
          .from('profiles')
          .stream(primaryKey: ['id'])
          .eq('id', uid)
          .map((rows) => rows.isEmpty ? null : AppUser.fromRow(rows.first));

  Future<AppUser?> getUser(String uid) async {
    if (_demo) return _mem.users[uid];
    final row =
        await _db.from('profiles').select().eq('id', uid).maybeSingle();
    return row == null ? null : AppUser.fromRow(row);
  }

  /// Every student profile (fine for a campus-sized community; add paging
  /// or server-side search if the user base grows large).
  Stream<List<AppUser>> allUsers() => _demo
      ? _mem.watch(() => _mem.users.values
          .where((u) => u.name.isNotEmpty)
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())))
      : _db.from('profiles').stream(primaryKey: ['id']).limit(500).map(
            (rows) => rows
                .map(AppUser.fromRow)
                .where((u) => u.name.isNotEmpty)
                .toList()
              ..sort((a, b) =>
                  a.name.toLowerCase().compareTo(b.name.toLowerCase())),
          );

  Future<void> saveProfile(AppUser user) async {
    if (_demo) {
      _mem.users[user.uid] = AppUser(
        uid: user.uid,
        name: user.name.trim(),
        email: user.email,
        department: user.department.trim(),
        bio: user.bio.trim(),
        teachSkills: user.teachSkills,
        learnSkills: user.learnSkills,
        createdAt: user.createdAt ?? DateTime.now(),
      );
      _mem.notify();
      return;
    }
    await _db.from('profiles').upsert(user.toProfileRow());
  }

  // ------------------------------------------------------------- requests

  List<SwapRequest> _sortedRequests(List<Map<String, dynamic>> rows) =>
      rows.map(SwapRequest.fromRow).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<SwapRequest> _memRequests(bool Function(SwapRequest) test) =>
      _mem.requests.where(test).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Stream<List<SwapRequest>> incomingRequests(String uid) => _demo
      ? _mem.watch(() => _memRequests((r) => r.toId == uid))
      : _db
          .from('requests')
          .stream(primaryKey: ['id'])
          .eq('to_id', uid)
          .map(_sortedRequests);

  Stream<List<SwapRequest>> outgoingRequests(String uid) => _demo
      ? _mem.watch(() => _memRequests((r) => r.fromId == uid))
      : _db
          .from('requests')
          .stream(primaryKey: ['id'])
          .eq('from_id', uid)
          .map(_sortedRequests);

  /// Sends an exchange request. Returns false if a pending request to the
  /// same student already exists.
  Future<bool> sendRequest({
    required AppUser from,
    required AppUser to,
    required String offerSkill,
    required String wantSkill,
    required String message,
  }) async {
    if (_demo) {
      final dup = _mem.requests.any((r) =>
          r.fromId == from.uid &&
          r.toId == to.uid &&
          r.status == RequestStatus.pending);
      if (dup) return false;
      _mem.requests.add(SwapRequest(
        id: _mem.newId('r'),
        fromId: from.uid,
        fromName: from.name,
        toId: to.uid,
        toName: to.name,
        offerSkill: offerSkill,
        wantSkill: wantSkill,
        message: message.trim(),
        status: RequestStatus.pending,
        createdAt: DateTime.now(),
      ));
      _mem.notify();
      return true;
    }
    try {
      await _db.from('requests').insert({
        'from_id': from.uid,
        'from_name': from.name,
        'to_id': to.uid,
        'to_name': to.name,
        'offer_skill': offerSkill,
        'want_skill': wantSkill,
        'message': message.trim(),
      });
      return true;
    } on PostgrestException catch (e) {
      // requests_one_pending: a pending request to this student exists.
      if (e.code == '23505') return false;
      rethrow;
    }
  }

  /// Accepts a request and opens (or reuses) the chat between both students.
  /// Runs as one transaction in the `accept_request` database function.
  Future<String> acceptRequest(SwapRequest r) async {
    final chatId = chatIdFor(r.fromId, r.toId);
    if (_demo) {
      _mem.setStatus(r.id, RequestStatus.accepted);
      _mem.addMessage(
        chatId,
        r.toId,
        'Exchange accepted: ${r.offerSkill} ⇄ ${r.wantSkill}. Let\'s plan a session!',
        names: {r.fromId: r.fromName, r.toId: r.toName},
      );
      return chatId;
    }
    final id = await _db
        .rpc<String>('accept_request', params: {'p_request_id': r.id});
    return id;
  }

  Future<void> rejectRequest(SwapRequest r) => _setStatus(r, RequestStatus.rejected);

  Future<void> completeRequest(SwapRequest r) =>
      _setStatus(r, RequestStatus.completed);

  /// The sender can withdraw a request while it is still pending.
  Future<void> cancelRequest(SwapRequest r) async {
    if (_demo) {
      _mem.requests.removeWhere((x) => x.id == r.id);
      _mem.notify();
      return;
    }
    await _db.from('requests').delete().eq('id', r.id);
  }

  Future<void> _setStatus(SwapRequest r, RequestStatus status) async {
    if (_demo) {
      _mem.setStatus(r.id, status);
      return;
    }
    await _db
        .from('requests')
        .update({'status': status.name}).eq('id', r.id);
  }

  // ----------------------------------------------------------------- chat

  /// One chat per pair of students, independent of who started it.
  /// Matches the id built by the `accept_request` database function.
  static String chatIdFor(String a, String b) {
    final ids = [a, b]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  /// Row-level security only returns chats this student is part of.
  Stream<List<ChatThread>> chatsFor(String uid) => _demo
      ? _mem.watch(() => _mem.chats.values
          .where((c) => c.participants.contains(uid))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)))
      : _db.from('chats').stream(primaryKey: ['id']).map((rows) => rows
          .map(ChatThread.fromRow)
          .where((c) => c.participants.contains(uid))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)));

  Stream<ChatThread?> chatStream(String chatId) => _demo
      ? _mem.watch(() => _mem.chats[chatId])
      : _db
          .from('chats')
          .stream(primaryKey: ['id'])
          .eq('id', chatId)
          .map((rows) => rows.isEmpty ? null : ChatThread.fromRow(rows.first));

  /// Newest first (the chat list is drawn bottom-up).
  Stream<List<ChatMessage>> messages(String chatId) => _demo
      ? _mem.watch(() => List<ChatMessage>.of(_mem.messages[chatId] ?? const []))
      : _db
          .from('messages')
          .stream(primaryKey: ['id'])
          .eq('chat_id', chatId)
          .order('created_at', ascending: false)
          .limit(200)
          .map((rows) => rows.map(ChatMessage.fromRow).toList());

  /// The chat preview (last message, time) is updated by a database trigger.
  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String text,
  }) async {
    if (_demo) {
      _mem.addMessage(chatId, senderId, text.trim());
      final other = chatId.split('_').firstWhere((id) => id != senderId,
          orElse: () => senderId);
      _mem.scheduleReply(chatId, other);
      return;
    }
    await _db.from('messages').insert({
      'chat_id': chatId,
      'sender_id': senderId,
      'text': text.trim(),
    });
  }
}
