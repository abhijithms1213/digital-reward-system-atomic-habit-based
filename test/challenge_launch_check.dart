import 'package:drewardsystem/screens/home/model/challenge_launch.dart';

void main() {
  final row = <String, dynamic>{'name': 'Read', 'musicPath': 'legacy.mp3'};
  final fresh = challengeLaunch(row, {}, 0);
  assert(fresh.day == 1 && fresh.initialElapsed == 0);
  assert(fresh.musicPath == 'legacy.mp3' && fresh.previewBackground);
  final resumed = challengeLaunch(
    {
      ...row,
      'taskEnd': 123456,
      'challengeState': {'elapsed': 42, 'practiceStarted': true},
      'backgroundPath': null,
      'affirmationMusicPath': 'custom.mp3',
      'zenApps': ['example.app'],
    },
    {},
    89,
  );
  assert(resumed.day == 90 && resumed.initialElapsed == 42);
  assert(resumed.initialPracticeStarted && !resumed.previewBackground);
  assert(resumed.restoredEnd?.millisecondsSinceEpoch == 123456);
  assert(resumed.musicPath == 'custom.mp3');
  assert(resumed.zenPackages.single == 'example.app');
}
