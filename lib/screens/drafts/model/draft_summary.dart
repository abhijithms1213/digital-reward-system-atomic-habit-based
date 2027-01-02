class DraftSummary {
  DraftSummary(this.id, Map data) {
    final title = (data['name'] as String? ?? '').trim();
    name = title.isEmpty ? 'Untitled habit' : title;
    final step = ((data['step'] as int?) ?? 0).clamp(0, 4);
    const legacy = [
      'Habit type',
      'Name and style',
      'Tracking goal',
      'Reward animation',
      'Daily reminder',
    ];
    position = (data['position'] as int? ?? step) + 1;
    total = data['total'] as int? ?? 5;
    label = data['stepLabel'] as String? ?? legacy[step];
  }
  final int id;
  late final String name, label;
  late final int position, total;
}
