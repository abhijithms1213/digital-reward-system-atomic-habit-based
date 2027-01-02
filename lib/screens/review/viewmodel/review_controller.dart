import 'dart:async';
import 'package:drewardsystem/screens/review/model/review_item.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import 'package:drewardsystem/core/notifications/habit_reminders.dart';

Future<bool> scheduleReviews(List<int> times) async {
  final reminders = HabitReminders.instance;
  if (!reminders.supported) return true;
  try {
    if (!await reminders.requestPermission()) return false;
    for (var i = 0; i < 2; i++) {
      await reminders.schedule(2147483640 + i, 'Review your habits', times[i]);
    }
    return true;
  } catch (_) {
    return false;
  }
}

class ReviewSettingsModel {
  ReviewSettingsModel(this._store, this._id) {
    final row = _store.box.get(_id)!;
    times = List<int>.from(row['times']);
    seconds = row['seconds'] as int;
  }
  final HabitStore _store;
  final int _id;
  late final List<int> times;
  late int seconds;
  static const durations = [10, 30, 60];

  Future<bool> save() async {
    final row = _store.box.get(_id)!;
    await _store.box.put(_id, {...row, 'times': times, 'seconds': seconds});
    return scheduleReviews(times);
  }
}

class ReviewController extends GetxController {
  ReviewController(HabitStore store, int id, this._visible, this._finish)
    : left = store.box.get(id)!['seconds'] as int,
      items = [
        for (final key in store.habitIds)
          if (key != id) _item(store.box.get(key)!),
      ];

  static ReviewItem _item(Map row) => (
    name: row['name'] as String,
    goal: (row['challenge']?['goal'] ?? row['goal'] ?? '').toString().trim(),
    cue: (row['habitStacking'] ?? '').toString().trim(),
  );

  final List<ReviewItem> items;
  final bool Function() _visible;
  final VoidCallback _finish;
  int left;
  late final Timer _timer;
  late final AppLifecycleListener _lifecycle;
  bool _active = true;

  @override
  void onInit() {
    super.onInit();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) => _active = state == AppLifecycleState.resumed,
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_active || !_visible()) return;
      if (--left == 0) {
        timer.cancel();
        _finish();
      } else {
        update();
      }
    });
  }

  @override
  void onClose() {
    _timer.cancel();
    _lifecycle.dispose();
    super.onClose();
  }
}
