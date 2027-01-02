import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

class QuickGoalsController {
  late final Box<Map> _box;

  Future<void> load() async {
    const name = 'quick_goals_v1';
    final path = kIsWeb || Hive.isBoxOpen(name)
        ? null
        : (await getApplicationSupportDirectory()).path;
    _box = await Hive.openBox<Map>(name, path: path);
  }

  Iterable<int> get ids => _box.keys.cast<int>().toList().reversed;
  String title(int id) => _box.get(id)!['title'] as String;
  List<Map> tasks(int id) => List<Map>.from(_box.get(id)!['tasks']);
  bool complete(int id) => _box.get(id)!['done'] as bool;

  // Goals saved before deadlines existed use their last subtask date.
  DateTime? deadline(int id) =>
      _box.get(id)!['deadline'] as DateTime? ?? _latest(tasks(id));

  DateTime? _latest(List<Map> plan) {
    DateTime? last;
    for (final task in plan) {
      final day = task['day'] as DateTime;
      if (last == null || day.isAfter(last)) last = day;
    }
    return last;
  }

  int? start(int id) => _box.get(id)!['start'] as int?;
  int? end(int id) => _box.get(id)!['end'] as int?;

  Future<void> save(
    String title,
    List<Map> plan, {
    int? id,
    DateTime? deadline,
    int? start, // optional time for the goal itself
    int? end,
    bool done = false, // used only when a goal has no tasks
  }) async {
    final sorted = [...plan]
      ..sort((a, b) {
        final day = (a['day'] as DateTime).compareTo(b['day']);
        return day != 0
            ? day
            : ((a['start'] as int?) ?? 1440).compareTo(b['start'] ?? 1440);
      });
    // The deadline is never earlier than the last subtask.
    var due = deadline;
    final last = _latest(sorted);
    if (last != null && (due == null || last.isAfter(due))) due = last;
    final goal = {
      'title': title,
      'deadline': due,
      'start': start,
      'end': end,
      'tasks': sorted,
      'done': sorted.isEmpty ? done : sorted.every((t) => t['done'] == true),
    };
    if (id == null) {
      await _box.add(goal);
    } else {
      await _box.put(id, goal);
    }
  }

  Future<void> check(int id, bool done, {int? index}) {
    final plan = tasks(id);
    for (var i = 0; i < plan.length; i++) {
      if (index == null || index == i) plan[i] = {...plan[i], 'done': done};
    }
    return save(
      title(id),
      plan,
      id: id,
      deadline: deadline(id),
      start: start(id),
      end: end(id),
      done: done,
    );
  }
}
