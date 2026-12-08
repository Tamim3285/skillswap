import 'dart:async';

import '../models/app_user.dart';
import '../models/chat.dart';
import '../models/swap_request.dart';

/// In-memory backend used in demo mode, so the app can be shown without a
/// Supabase project. Start with:  flutter run --dart-define=DEMO=true
/// (or tap "Try demo mode" on the "Could not connect to Supabase" screen).
class DemoStore {
  DemoStore._() {
    _seed();
  }
  static final DemoStore instance = DemoStore._();

  /// True when the app is running on demo data.
  static bool enabled = const bool.fromEnvironment('DEMO');

  final _changes = StreamController<void>.broadcast();
  final Map<String, AppUser> users = {};
  final List<SwapRequest> requests = [];
  final Map<String, ChatThread> chats = {};
  final Map<String, List<ChatMessage>> messages = {}; // newest first
  String? currentUid;
  int _ids = 0;

  String newId(String prefix) => '$prefix${++_ids}';

  void notify() => _changes.add(null);

  /// Emits [read]() now and again after every change.
  Stream<T> watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  // ---------------------------------------------------------------- seed

  static const meUid = 'demo-me';

  void _seed() {
    final now = DateTime.now();
    void addUser(String uid, String name, String dept, String bio,
        List<String> teach, List<String> learn) {
      users[uid] = AppUser(
        uid: uid,
        name: name,
        email: '${name.split(' ').first.toLowerCase()}@campus.ac.kr',
        department: dept,
        bio: bio,
        teachSkills: teach,
        learnSkills: learn,
        createdAt: now,
      );
    }

    addUser(meUid, 'Mamun', 'Computer Science',
        'CS student. Happy to help with code and video edits!',
        ['Python', 'Video Editing', 'Data Structures'],
        ['Graphic Design', 'Korean', 'Public Speaking']);
    addUser('u-alex', 'Alex Kim', 'Software Engineering',
        'Love teaching Python basics. Free most evenings.',
        ['Python', 'Korean'], ['Guitar', 'Video Editing']);
    addUser('u-mina', 'Mina Lee', 'Visual Design',
        'Designer who wants to learn to code.',
        ['Graphic Design', 'Drawing'], ['Python', 'Excel']);
    addUser('u-jin', 'Jin Park', 'English Literature',
        'Native-level English tutor and debate club member.',
        ['English', 'Public Speaking'], ['Data Structures', 'Photography']);
    addUser('u-sara', 'Sara Choi', 'Business',
        'Spreadsheet nerd. Looking to pick up an instrument.',
        ['Excel', 'Photography'], ['Guitar', 'Korean']);
    addUser('u-david', 'David Oh', 'Music',
        'Guitarist for 8 years. Want to get into tech.',
        ['Guitar'], ['Web Development', 'Python']);
    addUser('u-yuna', 'Yuna Han', 'Korean Language',
        'Korean language TA, happy to do conversation practice.',
        ['Korean'], ['Machine Learning', 'English']);

    requests.add(SwapRequest(
      id: newId('r'),
      fromId: 'u-mina',
      fromName: 'Mina Lee',
      toId: meUid,
      toName: 'Mamun',
      offerSkill: 'Graphic Design',
      wantSkill: 'Python',
      message: 'Hi! I can teach you Figma and design basics if you help me '
          'with Python for my data class.',
      status: RequestStatus.pending,
      createdAt: now.subtract(const Duration(hours: 2)),
    ));
    requests.add(SwapRequest(
      id: newId('r'),
      fromId: meUid,
      fromName: 'Mamun',
      toId: 'u-jin',
      toName: 'Jin Park',
      offerSkill: 'Data Structures',
      wantSkill: 'Public Speaking',
      message: 'Want to swap? I have a presentation next week.',
      status: RequestStatus.pending,
      createdAt: now.subtract(const Duration(hours: 5)),
    ));
    final accepted = SwapRequest(
      id: newId('r'),
      fromId: meUid,
      fromName: 'Mamun',
      toId: 'u-alex',
      toName: 'Alex Kim',
      offerSkill: 'Video Editing',
      wantSkill: 'Korean',
      message: '',
      status: RequestStatus.accepted,
      createdAt: now.subtract(const Duration(days: 1)),
    );
    requests.add(accepted);

    final chatId = chatIdFor(meUid, 'u-alex');
    final convo = [
      ('u-alex', 'Exchange accepted: Video Editing ⇄ Korean. Let\'s plan a session!', 70),
      ('u-alex', 'Hi! I can help with Korean conversation.', 60),
      (meUid, 'Great! I want to learn the basics first.', 55),
      ('u-alex', 'Let\'s plan a study session. Thursday 6pm at the library?', 40),
      (meUid, 'Perfect. I\'ll bring my laptop and show you DaVinci Resolve too.', 30),
    ];
    messages[chatId] = [
      for (final (sender, text, minsAgo) in convo.reversed)
        ChatMessage(
          id: newId('m'),
          senderId: sender,
          text: text,
          createdAt: now.subtract(Duration(minutes: minsAgo)),
        ),
    ];
    chats[chatId] = ChatThread(
      id: chatId,
      participants: [meUid, 'u-alex']..sort(),
      participantNames: const {meUid: 'Mamun', 'u-alex': 'Alex Kim'},
      lastMessage: convo.last.$2,
      lastSenderId: meUid,
      updatedAt: now.subtract(const Duration(minutes: 30)),
    );
  }

  static String chatIdFor(String a, String b) {
    final ids = [a, b]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  // ---------------------------------------------------------------- auth

  void signIn(String email) {
    final match = users.values.where(
        (u) => u.email.toLowerCase() == email.trim().toLowerCase());
    currentUid = match.isEmpty ? meUid : match.first.uid;
    notify();
  }

  void register(String name, String email) {
    final uid = newId('u-new');
    users[uid] = AppUser(uid: uid, name: name.trim(), email: email.trim());
    currentUid = uid;
    notify();
  }

  void signOut() {
    currentUid = null;
    notify();
  }

  // ------------------------------------------------------------ requests

  SwapRequest withStatus(SwapRequest r, RequestStatus s) => SwapRequest(
        id: r.id,
        fromId: r.fromId,
        fromName: r.fromName,
        toId: r.toId,
        toName: r.toName,
        offerSkill: r.offerSkill,
        wantSkill: r.wantSkill,
        message: r.message,
        status: s,
        createdAt: r.createdAt,
      );

  void setStatus(String requestId, RequestStatus status) {
    final i = requests.indexWhere((r) => r.id == requestId);
    if (i >= 0) requests[i] = withStatus(requests[i], status);
    notify();
  }

  // ---------------------------------------------------------------- chat

  void addMessage(String chatId, String senderId, String text,
      {Map<String, String>? names}) {
    final msg = ChatMessage(
      id: newId('m'),
      senderId: senderId,
      text: text,
      createdAt: DateTime.now(),
    );
    messages.putIfAbsent(chatId, () => []).insert(0, msg);
    final old = chats[chatId];
    final ids = chatId.split('_');
    chats[chatId] = ChatThread(
      id: chatId,
      participants: old?.participants ?? ids,
      participantNames: names ?? old?.participantNames ?? const {},
      lastMessage: text,
      lastSenderId: senderId,
      updatedAt: msg.createdAt,
    );
    notify();
  }

  static const _replies = [
    'Sounds good!',
    'Sure, that works for me.',
    'Thanks! See you then \u{1F44D}',
    'Can we also go over it again next week?',
  ];
  int _reply = 0;

  /// Makes the demo feel alive: the partner answers a moment later.
  void scheduleReply(String chatId, String fromUid) {
    Timer(const Duration(milliseconds: 1500), () {
      addMessage(chatId, fromUid, _replies[_reply++ % _replies.length]);
    });
  }
}
