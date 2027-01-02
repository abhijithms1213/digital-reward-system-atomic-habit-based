import 'package:flutter/material.dart';
import 'package:drewardsystem/screens/review/model/review_data.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';

class HomeSnapshot {
  HomeSnapshot(
    this.today,
    this.current,
    this.days,
    this.ids,
    this.completed,
    this.drafts,
  );
  final DateTime today, current;
  final List<DateTime> days;
  final List<int> ids;
  final int completed, drafts;
  HabitTileModel tile(HabitStore store, int index) =>
      HabitTileModel(store.box.get(ids[index])!, today, days);
}

class HabitTileModel {
  HabitTileModel(this._row, this.today, this.days)
    : checked = Set<String>.from(_row['days']);
  final Map _row;
  final DateTime today;
  final List<DateTime> days;
  final Set<String> checked;
  String get name => _row['name'] as String;
  int? get color => _row['color'] is int ? _row['color'] : null;
  String? get base => _row['baseMode'] ?? _row['mode'];
  Object? get icon => _row['icon'];
  bool get done => isChecked(today);
  int get streak => HabitStore.streak(checked, today);
  bool get canDelete => _row['mode'] == null || _row['custom'] == true;
  bool get hasSettings => _row['challenge'] is Map;
  bool get hasSummary => _row['kind'] != null;
  bool get canLog =>
      _row['kind'] == 'measurable' || _row['repeat'] == 'multiple';
  String get amount =>
      "${_row['amounts']?[dayKey(today)] ?? 0} ${_row['unit']}";
  String dayKey(DateTime day) => HabitStore.dayKey(day);
  bool isChecked(DateTime day) => checked.contains(dayKey(day));
  bool canCheck(DateTime day) =>
      _row['mode'] != reviewMode && !day.isAfter(today);
  String summary(String Function(TimeOfDay) formatTime) {
    final row = _row;
    if (row['mode'] == reviewMode) {
      return "${reviewsToday(row)}/2 check-ins today · ${row['seconds']} sec";
    }
    final labels = <String>[
      row['direction'] == 'quit' ? 'Quit habit' : 'Build habit',
      if (row['challenge'] != null)
        '${checked.length.clamp(0, 90)}/90 days completed',
      if (row['repeat'] == 'weekly' && row['kind'] == 'measurable')
        '${days.fold<double>(0, (total, day) => total + ((row['amounts']?[HabitStore.dayKey(day)] as num?)?.toDouble() ?? 0))}/${row['target']} ${row['unit']} this week'
      else if (row['repeat'] == 'weekly')
        '${days.where((day) => checked.contains(HabitStore.dayKey(day))).length}/${(row['target'] as num).toInt()} days this week'
      else if (row['repeat'] == 'multiple')
        'Multiple per day'
      else
        'Daily',
      if (row['kind'] == 'measurable' && row['repeat'] != 'weekly')
        '${row['direction'] == 'quit' ? 'Limit' : 'Goal'}: ${row['target']} ${row['unit']}',
      ...List<String>.from(row['categories'] as List? ?? []),
      if (row['reminderMinutes'] is int)
        formatTime(
          TimeOfDay(
            hour: (row['reminderMinutes'] as int) ~/ 60,
            minute: (row['reminderMinutes'] as int) % 60,
          ),
        ),
    ];
    return labels.join(' · ');
  }
}
