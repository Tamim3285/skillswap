import 'app_user.dart' show parseTime;

enum RequestStatus { pending, accepted, rejected, completed }

RequestStatus _statusFrom(String? value) => RequestStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => RequestStatus.pending,
    );

/// An exchange request: "I'll teach you [offerSkill] if you teach me [wantSkill]".
class SwapRequest {
  final String id;
  final String fromId;
  final String fromName;
  final String toId;
  final String toName;
  final String offerSkill;
  final String wantSkill;
  final String message;
  final RequestStatus status;
  final DateTime createdAt;

  const SwapRequest({
    required this.id,
    required this.fromId,
    required this.fromName,
    required this.toId,
    required this.toName,
    required this.offerSkill,
    required this.wantSkill,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  factory SwapRequest.fromRow(Map<String, dynamic> d) {
    return SwapRequest(
      id: d['id'] as String,
      fromId: (d['from_id'] as String?) ?? '',
      fromName: (d['from_name'] as String?) ?? '',
      toId: (d['to_id'] as String?) ?? '',
      toName: (d['to_name'] as String?) ?? '',
      offerSkill: (d['offer_skill'] as String?) ?? '',
      wantSkill: (d['want_skill'] as String?) ?? '',
      message: (d['message'] as String?) ?? '',
      status: _statusFrom(d['status'] as String?),
      createdAt: parseTime(d['created_at']) ?? DateTime.now(),
    );
  }

  /// The other student in this exchange, seen from [myUid].
  String otherId(String myUid) => myUid == fromId ? toId : fromId;
  String otherName(String myUid) => myUid == fromId ? toName : fromName;
}
