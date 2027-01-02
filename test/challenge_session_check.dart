import 'package:drewardsystem/screens/challenge/model/challenge_session.dart';

void main() {
  ChallengeSession session({
    bool rush = false,
    bool encouragement = false,
    num minutes = 1,
  }) => ChallengeSession(
    name: 'Read',
    plan: {
      'cravingMinutes': minutes,
      'encouragementMinutes': minutes,
      'affirmations': ['a', 'b', 'c', 'd', 'e'],
      'encouragements': ['A', 'B', 'C', 'D', 'E'],
    },
    day: 1,
    encouragement: encouragement,
    restoredEnd: null,
    onDeadline: null,
    zenPackages: const [],
    initialElapsed: 0,
    initialPracticeStarted: false,
    onProgress: null,
    musicPath: null,
    backgroundPath: null,
    taskMusicPath: null,
    rush: rush,
  );

  final normal = session();
  assert(normal.total == 360 && normal.phrases.length == 5);
  assert(normal.phraseIndex(12) == 1 && normal.phraseIndex(60) == 4);
  final rush = session(rush: true);
  assert(rush.total == 90 && rush.phrases.join() == 'abc');
  assert(session(minutes: .5).phrases.join() == 'abc');
  final after = session(encouragement: true, minutes: .5);
  assert(after.total == 30 && after.phrases.join() == 'ABC');
  assert(after.phraseIndex(9) == 0 && after.phraseIndex(10) == 1);
  assert(session(encouragement: true).total == 60);
}
