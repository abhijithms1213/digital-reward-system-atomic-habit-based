import 'dart:typed_data';

import 'package:drewardsystem/screens/habit_form/view/add_habit_page.dart';
import 'package:drewardsystem/screens/home/view/home_page.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:lottie/lottie.dart';

void main() {
  late HabitStore store;
  setUp(() async {
    store = HabitStore(
      await Hive.openBox<Map>('setup_test', bytes: Uint8List(0)),
    );
  });
  tearDown(() => store.box.close());

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }

  testWidgets('Challenge runs affirmations then practice and encouragements', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: TrackerPage(store: store)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add habit'));
    await tester.pumpAndSettle();
    await next(tester);
    await tester.tap(find.text('90-day challenge'));
    await next(tester);
    await tester.tap(find.text('Meditation'));
    await next(tester);
    await tester.enterText(find.byType(TextField).first, 'Calm');
    await tester.enterText(find.byType(TextField).at(1), 'Focus');
    await next(tester);
    expect(find.text('5 min'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Advanced timing'));
    await tester.pumpAndSettle();
    expect(find.text('30 sec'), findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      final tile = find.text('30 sec').at(i);
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
    }
    await next(tester);
    for (var i = 0; i < 5; i++) {
      await tester.enterText(find.byType(TextField).at(i), 'Well done $i');
    }
    for (var i = 0; i < 4; i++) {
      await next(tester);
    }
    await tester.tap(find.text('Save habit'));
    await tester.pumpAndSettle();
    final plan = store.box.values.single['challenge'];
    expect(plan['encouragementMinutes'], 0.5);
    await tester.tap(find.byTooltip('Open reward for Meditation'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Begin'));
    await tester.pump();
    expect(find.textContaining('Calm'), findsOneWidget);
    await tester.pump(const Duration(seconds: 15));
    expect(find.textContaining('Focus'), findsOneWidget);
    await tester.pump(const Duration(seconds: 15));
    await tester.tap(find.text('Start task'));
    await tester.pump();
    expect(find.text('00:30'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    expect(find.textContaining('Well done'), findsNothing);
    expect(find.text('Continue to reward'), findsOneWidget);
    expect(store.box.values.single['days'], isEmpty);
  });

  testWidgets('Setup validates names and retains choices when going back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: AddHabitPage(store: store)));
    expect(find.text('Measurable'), findsNothing);
    expect(find.text('Tick'), findsNothing);
    expect(find.text('Build a habit'), findsOneWidget);
    await tester.tap(find.text('Quit a habit'));
    await next(tester);
    await next(tester);
    expect(find.text('Enter a habit name to continue.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Read 20 minutes');
    await next(tester);
    await tester.tap(find.text('Weekly goal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '5');
    await tester.ensureVisible(find.text('Study'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study'));
    await next(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      '5',
    );
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Study'))
          .selected,
      isTrue,
    );
    await next(tester);
    await tester.tap(find.byType(RewardChoice).at(1));
    await next(tester);
    await tester.tap(find.text('Save habit'));
    await tester.pumpAndSettle();
    final row = store.box.values.single;
    expect(row['name'], 'Read 20 minutes');
    expect(row['kind'], 'tick');
    expect(row['direction'], 'quit');
    expect(row['target'], 5);
    expect(row['categories'], ['Study']);
    expect(row['baseMode'], 'Dev');
    expect(row['icon'], 'book');
    expect(row['color'], isA<int>());
    expect(row['reminderMinutes'], isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Holding previews only while held and does not select the reward',
    (tester) async {
      await tester.pumpWidget(MaterialApp(home: AddHabitPage(store: store)));
      await next(tester);
      await next(tester);
      await tester.enterText(find.byType(TextField).first, 'Walk');
      await next(tester);
      await next(tester);
      final choice = find.byType(RewardChoice).at(1);
      final animation = tester.widget<Lottie>(
        find.descendant(of: choice, matching: find.byType(Lottie)),
      );
      final controller = animation.controller! as AnimationController;
      expect(controller.isAnimating, isFalse);
      expect(tester.widget<RewardChoice>(choice).selected, isFalse);
      final gesture = await tester.startGesture(tester.getCenter(choice));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Previewing…'), findsOneWidget);
      expect(controller.isAnimating, isTrue);
      expect(tester.widget<RewardChoice>(choice).selected, isFalse);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(controller.isAnimating, isFalse);
      expect(controller.value, 0);
      expect(tester.widget<RewardChoice>(choice).selected, isFalse);
      await tester.tap(choice);
      await tester.pumpAndSettle();
      expect(tester.widget<RewardChoice>(choice).selected, isTrue);
    },
  );

  test(
    'Measured goals use amounts and quit limits, preserving history',
    () async {
      await store.addCustom(
        'Read',
        'reading',
        settings: {'kind': 'measurable', 'direction': 'build', 'target': 20.0},
      );
      final id = store.box.keys.single as int;
      final today = DateTime(2026, 12, 30);
      await store.logAmount(id, today, 10);
      expect(store.box.get(id)!['days'], isEmpty);
      await store.logAmount(id, today, 20);
      expect(store.box.get(id)!['days'], [HabitStore.dayKey(today)]);
      await store.box.put(id, {
        ...store.box.get(id)!,
        'direction': 'quit',
        'target': 2.0,
      });
      await store.logAmount(id, today, 3);
      expect(store.box.get(id)!['days'], isEmpty);
      await store.logAmount(id, today, 0);
      expect(store.box.get(id)!['days'], [HabitStore.dayKey(today)]);
      expect(store.box.get(id)!['amounts'][HabitStore.dayKey(today)], 0);
    },
  );
}
