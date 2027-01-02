import 'package:drewardsystem/core/notifications/habit_reminders.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const notifications = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  const timezone = MethodChannel('flutter_timezone');
  final calls = <MethodCall>[];
  var allowed = true;
  var failSchedule = false;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls.clear();
    allowed = true;
    failSchedule = false;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(timezone, (_) async => 'Asia/Kolkata');
    messenger.setMockMethodCallHandler(notifications, (call) async {
      calls.add(call);
      if (call.method == 'initialize') return true;
      if (call.method == 'requestNotificationsPermission') return allowed;
      if (call.method == 'zonedSchedule' && failSchedule) {
        throw PlatformException(code: 'schedule_failed');
      }
      return null;
    });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(timezone, null);
    messenger.setMockMethodCallHandler(notifications, null);
  });

  test('Permission denial does not schedule a notification', () async {
    allowed = false;
    expect(await HabitReminders().requestPermission(), isFalse);
    expect(calls.where((call) => call.method == 'zonedSchedule'), isEmpty);
  });

  test(
    'Saved reminder repeats in local time and deletion cancels it',
    () async {
      final store = HabitStore(
        await Hive.openBox<Map>('reminder_test', bytes: Uint8List(0)),
      );
      addTearDown(store.box.close);
      await store.addCustom(
        'Read',
        'reading',
        settings: {'reminderMinutes': 9 * 60 + 15},
      );
      final scheduled =
          calls.singleWhere((call) => call.method == 'zonedSchedule').arguments
              as Map;
      expect(scheduled['title'], 'Read');
      expect(scheduled['timeZoneName'], 'Asia/Kolkata');
      expect(scheduled['scheduledDateTime'], contains('09:15:00'));
      expect(scheduled['matchDateTimeComponents'], 0);
      final id = store.box.keys.single as int;
      await store.delete(id);
      expect(store.box.values, isEmpty);
      expect(calls.last.method, 'cancel');
      expect((calls.last.arguments as Map)['id'], id);
    },
  );

  test(
    'Failed scheduling rolls back the habit so retry cannot duplicate it',
    () async {
      final store = HabitStore(
        await Hive.openBox<Map>('failed_reminder_test', bytes: Uint8List(0)),
      );
      addTearDown(store.box.close);
      failSchedule = true;
      await expectLater(
        store.addCustom('Walk', 'default', settings: {'reminderMinutes': 540}),
        throwsA(isA<PlatformException>()),
      );
      expect(store.box.values, isEmpty);
    },
  );
  test('A failed reminder keeps a resumed draft available for retry', () async {
    final store = HabitStore(
      await Hive.openBox<Map>('draft_reminder_failure', bytes: Uint8List(0)),
    );
    addTearDown(store.box.close);
    final data = <String, dynamic>{
      'name': 'Read',
      'step': 4,
      'reminder': true,
      'reminderMinutes': 540,
    };
    final id = await store.saveDraft(data);
    expect(calls.where((call) => call.method == 'zonedSchedule'), isEmpty);
    failSchedule = true;
    await expectLater(
      store.addCustom(
        'Read',
        'reading',
        draftId: id,
        settings: {'reminderMinutes': 540},
      ),
      throwsA(isA<PlatformException>()),
    );
    expect(store.draftIds, [id]);
    expect(store.habitIds, isEmpty);
    expect(store.box.get(id)!['draftData'], data);
  });
}
