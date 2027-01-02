import '../model/challenge_launch.dart';
import 'package:flutter/material.dart';
import '../../../core/storage/habit_store.dart';
import '../../challenge/model/rush_mode.dart';
import '../../review/model/review_data.dart';
import '../../lottie/model/habit_models.dart';

class HomeActions {
  final HabitStore store;
  const HomeActions(this.store);
  bool completedToday(int id) {
    final row = store.box.get(id);
    return (row?['days'] as List? ?? const []).contains(
      HabitStore.dayKey(DateTime.now()),
    );
  }

  ChallengeLaunch? pendingChallenge(int id) {
    final row = store.box.get(id)!;
    final plan = row['challenge'];
    if (plan is! Map) return null;
    final count = (row['days'] as List).length;
    if (count >= 90 || store.isDoneToday(row['mode'])) return null;
    return challengeLaunch(row, plan, count);
  }

  bool hasDeadline(int id) => store.box.get(id)?['taskEnd'] != null;
  ({String name, String unit, String value}) progressEntry(
    int id,
    DateTime day,
  ) {
    final row = store.box.get(id)!;
    return (
      name: row['name'] as String,
      unit: "${row['unit']}",
      value: "${row['amounts']?[HabitStore.dayKey(day)] ?? 0}",
    );
  }

  Future<void> delete(int id) => store.delete(id);
  Future<void> check(int id, DateTime day, bool done) =>
      store.check(id, day, done);
  Future<void> logAmount(int id, DateTime day, double amount) =>
      store.logAmount(id, day, amount);

  int? restoreTask() {
    for (final id in store.habitIds) {
      final row = store.box.get(id)!;
      if (row['taskEnd'] is int && row['challenge'] is Map) {
        RushMode.enabled.value = row['taskRush'] == true;
        return id;
      }
    }

    return null;
  }

  static const reviewTimes = [540, 1260];
  bool get hasReview => store.habitIds.any((id) => isReview(id));
  bool isReview(int id) => store.box.get(id)?['mode'] == reviewMode;
  Future<void> createReview() async {
    await store.box.add({
      'mode': reviewMode,
      'name': 'Review your habits',
      'days': <String>[],
      'times': reviewTimes,
      'seconds': 30,
      'target': 2,
      'kind': 'review',
      'color': 0xffb78617,
    });
  }

  Future<bool> canReview(int id, {required bool reset}) async {
    final row = store.box.get(id)!;
    if (reset) {
      await store.box.put(id, {
        ...row,
        'days': <String>[],
        'amounts': <String, dynamic>{},
      });
    }

    return reviewsToday(store.box.get(id)!) < 2;
  }

  Future<int?> recordReview(int id) async {
    final count = reviewsToday(store.box.get(id)!) + 1;
    if (count > 2) return null;
    await store.logAmount(id, DateTime.now(), count.toDouble());

    return count;
  }

  bool hasProgress(int id) {
    final row = store.box.get(id);
    if (row == null) return false;
    return (row['mode'] == reviewMode && reviewsToday(row) > 0) ||
        row['challengeState'] != null ||
        row['taskEnd'] != null ||
        store.isDoneToday(row['mode']);
  }

  Future<void> resetToday(int id) async {
    await store.check(id, DateTime.now(), false);
    await store.box.put(id, {
      ...store.box.get(id)!,
      'challengeState': null,
      'taskEnd': null,
      'taskRush': null,
    });
  }

  Future<Map<String, dynamic>> rewardArguments(int id) async {
    var row = store.box.get(id)!;
    if (row['mode'] == null) {
      // Link older habits to a reward without losing their check-in history.
      await store.box.put(id, {
        ...row,
        'mode': 'custom:legacy:$id',
        'custom': true,
        'baseMode': Categories.defaults.first.modeName,
        'lottieResource': Categories.defaults.first.lottieResource,
      });
      row = store.box.get(id)!;
    }
    final mode = row['mode'] as String?;
    final category = row['custom'] == true
        ? store.customCategories().firstWhere((item) => item.modeName == mode)
        : Categories.defaults.firstWhere(
            (item) => item.modeName == mode,
            orElse: () => Categories.defaults.first,
          );

    return {
      'category': category,
      if (row['challenge'] is Map) 'challenge': row['challenge'],
    };
  }

  ({
    int habitId,
    DateTime today,
    String name,
    Set<String> checked,
    List<DateTime> days,
    int streak,
    bool done,
  })?
  focused(String mode, bool monthView) {
    final today = DateUtils.dateOnly(DateTime.now());
    int? id;
    for (final key in store.habitIds) {
      if (store.box.get(key)!['mode'] == mode) {
        id = key;
        break;
      }
    }

    if (id == null) return null;
    final habitId = id;
    final row = store.box.get(habitId)!;
    final name = row['name'] as String? ?? mode;
    final checked = Set<String>.from(row['days'] as List? ?? const []);
    final weekStart = DateUtils.addDaysToDate(today, 1 - today.weekday);
    final monthStart = DateTime(today.year, today.month, 1);
    final monthEnd = DateTime(today.year, today.month + 1, 0);
    final days = monthView
        ? List.generate(
            monthEnd.day,
            (index) => DateUtils.addDaysToDate(monthStart, index),
          )
        : List.generate(
            7,
            (index) => DateUtils.addDaysToDate(weekStart, index),
          );
    final streak = store.streakForMode(mode, today);

    return (
      habitId: habitId,
      today: today,
      name: name,
      checked: checked,
      days: days,
      streak: streak,
      done: store.isDoneToday(mode, today),
    );
  }
}

class ChallengeProgressWriter {
  ChallengeProgressWriter(this.store, this.id);
  final HabitStore store;
  final int id;
  Future<void> progressWrite = Future.value();
  Future<void> saveTask(DateTime? end) async {
    await progressWrite;
    final current = store.box.get(id);
    if (current == null) return;
    final updated = Map.of(current);
    if (end == null) {
      updated.remove('taskEnd');
      updated.remove('taskRush');
      updated.remove('challengeState');
    } else {
      updated['taskEnd'] = end.millisecondsSinceEpoch;
      updated['taskRush'] = RushMode.enabled.value;
    }
    await store.box.put(id, updated);
  }

  Future<void> saveProgress(int elapsed, bool practiceStarted) async {
    progressWrite = progressWrite.then((_) async {
      final current = store.box.get(id);
      if (current == null) return;
      await store.box.put(id, {
        ...current,
        'challengeState': {
          'elapsed': elapsed,
          'practiceStarted': practiceStarted,
        },
      });
    });
    await progressWrite;
  }
}
