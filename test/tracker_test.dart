import 'dart:io';
import 'dart:typed_data';

import 'package:drewardsystem/screens/home/view/home_page.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory dir;
  late HabitStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('habit_test');
    store = HabitStore(await Hive.openBox<Map>('test', path: dir.path));
  });
  tearDown(() async {
    await store.box.close();
    await dir.delete(recursive: true);
  });

  test(
    'Daily checks persist independently across years and restarts',
    () async {
      final id = await store.add('Read');
      final other = await store.add('Run');
      await store.check(id, DateTime(2025, 12, 31, 23), true);
      await store.check(id, DateTime(2026), true);
      await store.check(id, DateTime(2026), false);
      await store.box.close();
      store = HabitStore(await Hive.openBox<Map>('test', path: dir.path));
      expect(store.box.get(id)!['days'], ['2025-12-31']);
      expect(store.box.get(other)!['days'], isEmpty);
    },
  );

  testWidgets('Add a habit, check today and review the previous week', (
    tester,
  ) async {
    final store = HabitStore(
      await Hive.openBox<Map>("ui", bytes: Uint8List(0)),
    );
    addTearDown(store.box.close);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: TrackerPage(store: store)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add habit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Normal'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Walk');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save habit'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    final boxes = find.byType(Checkbox);
    expect(boxes, findsNWidgets(7));
    final today = DateTime.now().weekday - 1;
    for (var i = 0; i < 7; i++) {
      expect(
        tester.widget<Checkbox>(boxes.at(i)).onChanged != null,
        i <= today,
      );
    }
    await tester.tap(boxes.at(today));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1 today'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous week'));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(boxes.at(today)).value, false);
    await tester.tap(find.byTooltip('Next week'));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(boxes.at(today)).value, true);
  });
}
