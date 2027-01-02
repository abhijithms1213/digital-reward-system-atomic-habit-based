class ChallengeSession {
  ChallengeSession({
    required this.name,
    required this.plan,
    required this.day,
    required this.encouragement,
    required this.restoredEnd,
    required this.onDeadline,
    required this.zenPackages,
    required this.initialElapsed,
    required this.initialPracticeStarted,
    required this.onProgress,
    required this.musicPath,
    required this.backgroundPath,
    required this.taskMusicPath,
    required this.rush,
  });
  final bool rush;
  final String name;
  final Map plan;
  final int day;
  final bool encouragement;
  final DateTime? restoredEnd;
  final void Function(DateTime?)? onDeadline;
  final List<String> zenPackages;
  final int initialElapsed;
  final bool initialPracticeStarted;
  final void Function(int elapsed, bool practiceStarted)? onProgress;
  final String? musicPath;
  final String? backgroundPath;
  final String? taskMusicPath;

  int get duration => rush ? 60 : _seconds('minutes', 300);
  int get phraseTime => rush
      ? 30
      : _seconds(encouragement ? 'encouragementMinutes' : 'cravingMinutes', 60);
  int get total => phraseTime + (encouragement ? 0 : duration);

  int _seconds(String key, int fallback) {
    final minutes = num.tryParse('${plan[key]}');
    if (minutes == null || !minutes.isFinite || minutes < .5) return fallback;
    return (minutes * 60).round();
  }

  List<String> get phrases {
    final value = plan[encouragement ? 'encouragements' : 'affirmations'];
    if (value is! Iterable) return const [];
    // A 30-second phrase window cannot comfortably display all five entries.
    // Keep the same three-entry limit used by Rush mode for this short case.
    final limit = phraseTime <= 30 || rush ? 3 : 5;
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .take(limit)
        .toList();
  }

  int phraseIndex(int elapsed) {
    final count = phrases.length;
    return count == 0 ? 0 : (elapsed * count ~/ phraseTime).clamp(0, count - 1);
  }
}
