int reviewPoints(Set<String> completedDays, DateTime now) {
  // Use calendar dates so daylight saving changes never cost an extra point.
  final today = DateTime.utc(now.year, now.month, now.day);
  final dates =
      completedDays
          .map((key) => DateTime.parse('${key}T00:00:00Z'))
          .where((date) => !date.isAfter(today))
          .toList()
        ..sort();
  if (dates.isEmpty) return 0;

  var points = 0;
  var nextDay = dates.first;
  for (final date in dates) {
    final missed = date.difference(nextDay).inDays;
    points = ((points - missed).clamp(0, 90) + 1).clamp(0, 90);
    nextDay = date.add(const Duration(days: 1));
  }
  // Only closed days can incur a penalty.
  final missed = today.isAfter(nextDay) ? today.difference(nextDay).inDays : 0;
  return (points - missed).clamp(0, 90);
}
