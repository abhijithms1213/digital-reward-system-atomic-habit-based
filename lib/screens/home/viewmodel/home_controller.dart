import 'package:flutter/material.dart';
import 'package:drewardsystem/screens/home/model/home_snapshot.dart';
import 'package:drewardsystem/screens/review/model/review_data.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';

class HomeController {
  HomeController({HabitStore? store})
    : database = store == null ? HabitStore.open() : Future.value(store);

  Future<HabitStore> database;
  void retry() => database = HabitStore.open();

  DateTime? _week;
  void moveWeek(DateTime start, int delta) =>
      _week = DateUtils.addDaysToDate(start, delta * 7);
  void showToday() => _week = null;
  HomeSnapshot load(HabitStore store) {
    final today = DateUtils.dateOnly(DateTime.now());
    final current = DateUtils.addDaysToDate(today, 1 - today.weekday);
    final start = _week ?? current;
    final days = List.generate(7, (i) => DateUtils.addDaysToDate(start, i));

    final ids = [...store.habitIds]
      ..sort((a, b) {
        final aReview = store.box.get(a)?['mode'] == reviewMode;
        final bReview = store.box.get(b)?['mode'] == reviewMode;
        if (aReview == bReview) return 0;
        return aReview ? -1 : 1;
      });
    final completed = ids
        .where(
          (id) => store.box.get(id)!['days'].contains(HabitStore.dayKey(today)),
        )
        .length;

    return HomeSnapshot(
      today,
      current,
      days,
      ids,
      completed,
      store.draftIds.length,
    );
  }
}
