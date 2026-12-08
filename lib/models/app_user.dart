/// Lower-cases and trims a skill so "Python " and "python" match.
String normalizeSkill(String skill) => skill.trim().toLowerCase();

/// Reads a Postgres timestamptz (ISO-8601 string) as local time.
DateTime? parseTime(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String department;
  final String bio;
  final List<String> teachSkills;
  final List<String> learnSkills;
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.department = '',
    this.bio = '',
    this.teachSkills = const [],
    this.learnSkills = const [],
    this.createdAt,
  });

  /// A profile is ready once the student has a name and at least one skill
  /// to teach and one to learn.
  bool get isProfileComplete =>
      name.trim().isNotEmpty && teachSkills.isNotEmpty && learnSkills.isNotEmpty;

  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  factory AppUser.fromRow(Map<String, dynamic> d) {
    return AppUser(
      uid: d['id'] as String,
      name: (d['name'] as String?) ?? '',
      email: (d['email'] as String?) ?? '',
      department: (d['department'] as String?) ?? '',
      bio: (d['bio'] as String?) ?? '',
      teachSkills: List<String>.from(d['teach_skills'] as List? ?? const []),
      learnSkills: List<String>.from(d['learn_skills'] as List? ?? const []),
      createdAt: parseTime(d['created_at']),
    );
  }

  /// Columns written by the profile editor.
  Map<String, dynamic> toProfileRow() => {
        'id': uid,
        'name': name.trim(),
        'email': email,
        'department': department.trim(),
        'bio': bio.trim(),
        'teach_skills': teachSkills,
        'learn_skills': learnSkills,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  AppUser copyWith({
    String? name,
    String? department,
    String? bio,
    List<String>? teachSkills,
    List<String>? learnSkills,
  }) =>
      AppUser(
        uid: uid,
        email: email,
        createdAt: createdAt,
        name: name ?? this.name,
        department: department ?? this.department,
        bio: bio ?? this.bio,
        teachSkills: teachSkills ?? this.teachSkills,
        learnSkills: learnSkills ?? this.learnSkills,
      );
}
