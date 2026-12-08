import 'package:flutter_test/flutter_test.dart';
import 'package:skillswap/models/app_user.dart';
import 'package:skillswap/services/matching.dart';

void main() {
  const me = AppUser(
    uid: 'me',
    name: 'Mamun',
    email: 'me@uni.ac.kr',
    teachSkills: ['Python', 'Video Editing'],
    learnSkills: ['Design', 'Korean'],
  );

  const mina = AppUser(
    uid: 'mina',
    name: 'Mina Lee',
    email: 'mina@uni.ac.kr',
    teachSkills: ['design'], // different case should still match
    learnSkills: ['python '],
  );
  const alex = AppUser(
    uid: 'alex',
    name: 'Alex Kim',
    email: 'alex@uni.ac.kr',
    teachSkills: ['Korean'],
    learnSkills: ['Guitar'],
  );
  const jin = AppUser(
    uid: 'jin',
    name: 'Jin Park',
    email: 'jin@uni.ac.kr',
    teachSkills: ['English'],
    learnSkills: ['Guitar'],
  );

  test('mutual swaps rank first, non-matches are excluded', () {
    final matches = findMatches(me, [jin, alex, mina, me]);
    expect(matches.map((m) => m.user.uid), ['mina', 'alex']);
    expect(matches.first.isMutual, isTrue);
    expect(matches.first.theyCanTeachMe, ['design']);
    expect(matches.first.iCanTeachThem, ['Python']);
    expect(matches[1].isMutual, isFalse);
  });

  test('search looks at names, departments and skills', () {
    expect(userMatchesQuery(mina, 'DES'), isTrue);
    expect(userMatchesQuery(alex, 'kim'), isTrue);
    expect(userMatchesQuery(jin, 'python'), isFalse);
    expect(userMatchesQuery(jin, ''), isTrue);
  });

  test('profile is complete only with teach and learn skills', () {
    expect(me.isProfileComplete, isTrue);
    expect(const AppUser(uid: 'x', name: 'X', email: '').isProfileComplete,
        isFalse);
    expect(me.initials, 'M');
    expect(mina.initials, 'ML');
  });
}
