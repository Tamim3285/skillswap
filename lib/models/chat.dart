import 'app_user.dart' show parseTime;

class ChatThread {
  final String id;
  final List<String> participants;
  final Map<String, String> participantNames;
  final String lastMessage;
  final String lastSenderId;
  final DateTime updatedAt;

  const ChatThread({
    required this.id,
    required this.participants,
    required this.participantNames,
    required this.lastMessage,
    required this.lastSenderId,
    required this.updatedAt,
  });

  factory ChatThread.fromRow(Map<String, dynamic> d) {
    final names = (d['participant_names'] as Map?) ?? const {};
    return ChatThread(
      id: d['id'] as String,
      participants: [d['user_a'] as String, d['user_b'] as String],
      participantNames:
          names.map((k, v) => MapEntry(k.toString(), v.toString())),
      lastMessage: (d['last_message'] as String?) ?? '',
      lastSenderId: (d['last_sender_id'] as String?) ?? '',
      updatedAt: parseTime(d['updated_at']) ?? DateTime.now(),
    );
  }

  String otherId(String myUid) =>
      participants.firstWhere((p) => p != myUid, orElse: () => myUid);

  String otherName(String myUid) =>
      participantNames[otherId(myUid)] ?? 'Student';
}

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
  });

  factory ChatMessage.fromRow(Map<String, dynamic> d) {
    return ChatMessage(
      id: d['id'] as String,
      senderId: (d['sender_id'] as String?) ?? '',
      text: (d['text'] as String?) ?? '',
      createdAt: parseTime(d['created_at']) ?? DateTime.now(),
    );
  }
}
