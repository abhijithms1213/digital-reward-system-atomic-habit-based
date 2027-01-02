typedef ChallengeLaunch = ({
  String name,
  Map plan,
  int day,
  List<String> zenPackages,
  DateTime? restoredEnd,
  int initialElapsed,
  bool initialPracticeStarted,
  String? backgroundPath,
  bool backgroundAffirmations,
  bool previewBackground,
  String? taskMusicPath,
  String? musicPath,
});

ChallengeLaunch challengeLaunch(Map row, Map plan, int count) {
  final savedState = row['challengeState'] as Map?;
  return (
    name: row['name'],
    plan: plan,
    day: count + 1,
    zenPackages: List<String>.from(row['zenApps'] as List? ?? const []),
    restoredEnd: row['taskEnd'] is int
        ? DateTime.fromMillisecondsSinceEpoch(row['taskEnd'])
        : null,
    initialElapsed: (savedState?['elapsed'] as num?)?.toInt() ?? 0,
    initialPracticeStarted: savedState?['practiceStarted'] == true,
    backgroundPath: row['backgroundPath'] as String?,
    backgroundAffirmations: row['backgroundAffirmations'] == true,
    previewBackground: !row.containsKey('backgroundPath'),
    taskMusicPath: row['taskMusicPath'] as String?,
    musicPath: (row['affirmationMusicPath'] ?? row['musicPath']) as String?,
  );
}
