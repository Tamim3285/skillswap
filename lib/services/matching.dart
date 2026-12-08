import '../models/app_user.dart';

/// A student whose skills complement mine.
class SkillMatch {
  final AppUser user;

  /// Skills they can teach that I want to learn.
  final List<String> theyCanTeachMe;

  /// Skills I can teach that they want to learn.
  final List<String> iCanTeachThem;

  const SkillMatch({
    required this.user,
    required this.theyCanTeachMe,
    required this.iCanTeachThem,
  });

  /// Both sides gain something: a true swap.
  bool get isMutual => theyCanTeachMe.isNotEmpty && iCanTeachThem.isNotEmpty;

  int get score =>
      theyCanTeachMe.length + iCanTeachThem.length + (isMutual ? 10 : 0);
}

List<String> _overlap(List<String> source, List<String> wanted) {
  final wantedSet = wanted.map(normalizeSkill).toSet();
  return source.where((s) => wantedSet.contains(normalizeSkill(s))).toList();
}

/// Finds students with complementary skills, best matches first.
/// Mutual swaps come before one-way matches.
List<SkillMatch> findMatches(AppUser me, Iterable<AppUser> others) {
  final matches = <SkillMatch>[];
  for (final other in others) {
    if (other.uid == me.uid) continue;
    final theyTeach = _overlap(other.teachSkills, me.learnSkills);
    final iTeach = _overlap(me.teachSkills, other.learnSkills);
    if (theyTeach.isEmpty && iTeach.isEmpty) continue;
    matches.add(SkillMatch(
      user: other,
      theyCanTeachMe: theyTeach,
      iCanTeachThem: iTeach,
    ));
  }
  matches.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.user.name.compareTo(b.user.name);
  });
  return matches;
}

/// Case-insensitive search over name, department and skills.
bool userMatchesQuery(AppUser user, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  return user.name.toLowerCase().contains(q) ||
      user.department.toLowerCase().contains(q) ||
      user.teachSkills.any((s) => s.toLowerCase().contains(q)) ||
      user.learnSkills.any((s) => s.toLowerCase().contains(q));
}
