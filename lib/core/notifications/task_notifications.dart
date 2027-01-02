import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'habit_reminders.dart';

class TaskNotifications {
  static const countdown = 2147483646;
  static const alert = 2147483647;
  final reminders = HabitReminders.instance;
  Future<void> _pending = Future.value();
  bool _allowed = false;
  bool _shown = false;
  bool _inexact = false;
  static const message = 'Time’s up. Tap to continue to your reward.';
  static const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'task_finished',
      'Task finished',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      onlyAlertOnce: true,
    ),
  );

  void finished(String name) {
    if (!_shown) return;
    _queue(() async {
      if (!_shown || !_inexact || !_allowed) return;
      await reminders.plugin.cancel(alert);
      await reminders.plugin.show(alert, name, message, details);
    });
  }

  // Serialize lifecycle changes so a late schedule cannot undo cancellation.
  void _queue(Future<void> Function() action) {
    _pending = _pending.then((_) => action()).catchError((Object error) {
      debugPrint('Task notification failed: $error');
    });
  }

  void prepare() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _queue(() async {
      _allowed = await reminders.requestPermission();
    });
  }

  void schedule(String name, DateTime end) {
    _shown = true;
    _queue(() async {
      if (!_allowed || !_shown) return;
      final plugin = reminders.plugin;
      final android = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final exact = await android?.canScheduleExactNotifications() ?? false;
      final left = end.difference(DateTime.now()).inMilliseconds;
      _inexact = !exact && left > 0;
      if (left <= 0) {
        await plugin.show(alert, name, message, details);
        return;
      }
      await plugin.zonedSchedule(
        alert,
        name,
        message,
        tz.TZDateTime.from(end, tz.local),
        details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    });
  }

  void show(String name, DateTime end) {
    _queue(() async {
      final left = end.difference(DateTime.now()).inMilliseconds;
      if (!_allowed || !_shown || left <= 0) return;
      await reminders.plugin.show(
        countdown,
        name,
        'Task in progress',
        NotificationDetails(
          android: AndroidNotificationDetails(
            'task_countdown_visible',
            'Task countdown',
            importance: Importance.high,
            priority: Priority.high,
            ongoing: true,
            autoCancel: false,
            onlyAlertOnce: true,
            ticker: 'Task timer is running',
            usesChronometer: true,
            chronometerCountDown: true,
            when: end.millisecondsSinceEpoch,
            timeoutAfter: left,
          ),
        ),
      );
    });
  }

  void hideCountdown() {
    if (!_shown) return;
    _queue(() async {
      if (_allowed) await reminders.plugin.cancel(countdown);
    });
  }

  void clear({bool force = false}) {
    if (!_shown && !force) return;
    _shown = false;
    _queue(() async {
      if (!_allowed) return;
      await reminders.plugin.cancel(alert);
      await reminders.plugin.cancel(countdown);
    });
  }
}
