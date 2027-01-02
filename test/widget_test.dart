import 'dart:typed_data';

import 'package:drewardsystem/main.dart';
import 'package:drewardsystem/screens/challenge/model/rush_mode.dart';
import 'package:drewardsystem/screens/lottie/viewmodel/lottie_controller.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

void main() {
  late Box<Map> box;
  setUp(() async {
    box = await Hive.openBox<Map>(HabitStore.boxName, bytes: Uint8List(0));
  });
  tearDown(() => box.close());

  List daysFor(String mode) =>
      box.values.firstWhere((row) => row['mode'] == mode)['days'] as List;

  tearDown(Get.reset);

  testWidgets('Habit rewards ignore repeated taps and return to idle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('My habits'), findsOneWidget);
    await tester.tap(find.byTooltip('Open reward for default'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      Colors.white,
    );
    expect(
      tester.getSize(find.bySemanticsLabel('Complete habit')),
      const Size(200, 100),
    );
    expect(find.text('Complete habit'), findsNothing);
    final c = Get.find<LottieController>();
    await tester.tap(find.bySemanticsLabel('Complete habit'));
    await tester.pump();
    expect(c.busy.value, isTrue);
    await c.reward();
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 4500));
    expect(c.busy.value, isFalse);
    expect(c.habit.value, 0);
    expect(daysFor('default'), [HabitStore.dayKey(DateTime.now())]);
    expect(daysFor('reading'), isEmpty);
    await tester.tap(find.byTooltip('About'));
    await tester.pumpAndSettle();
    expect(find.text('Why I built this app'), findsOneWidget);
  });

  testWidgets('Mini tasks fit a narrow screen and reset after five rewards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('My habits'), findsOneWidget);
    await tester.tap(find.byTooltip('Open reward for default'));
    await tester.pumpAndSettle();
    final c = Get.find<LottieController>();
    c.select(c.categories.last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    for (var i = 1; i <= 5; i++) {
      await tester.tap(find.bySemanticsLabel('Complete task $i/5'));
      await c.reward();
      expect(c.step.value, i);
      await tester.pump();
      await tester.pumpAndSettle();
      if (i < 5) expect(box.values.every((row) => row['days'].isEmpty), isTrue);
    }
    await tester.tap(find.bySemanticsLabel('Reset tasks'));
    await tester.pump();
    expect(c.step.value, 0);
    expect(c.celebration.value, 0);
    expect(daysFor('mini 03'), [HabitStore.dayKey(DateTime.now())]);
    await tester.tap(find.bySemanticsLabel('Complete task 1/5'));
    c.select(c.categories.first);
    expect(c.selected.value.isMini, isTrue);
    await tester.pumpAndSettle();
    c.select(c.categories.first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(c.step.value, 0);
    expect(find.bySemanticsLabel('Complete habit'), findsOneWidget);
  });

  testWidgets('Created habits use one normal reward and complete in one tap', (
    tester,
  ) async {
    final category = await HabitStore(
      box,
    ).addCustom('Evening reading', 'reading');
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open reward for Evening reading'));
    await tester.pumpAndSettle();
    final controller = Get.find<LottieController>();
    expect(controller.selected.value.modeName, category.modeName);
    expect(controller.selected.value.lottieResource, category.lottieResource);
    expect(controller.selected.value.label, 'Evening reading');
    expect(controller.selected.value.isMini, isFalse);
    expect(find.bySemanticsLabel('Complete habit'), findsOneWidget);
    expect(find.textContaining('0/5 steps'), findsNothing);
    expect(daysFor(category.modeName), isEmpty);
    await tester.tap(find.bySemanticsLabel('Complete habit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 4500));
    expect(controller.busy.value, isFalse);
    expect(daysFor(category.modeName), [HabitStore.dayKey(DateTime.now())]);
    expect(daysFor('reading'), isEmpty);
    Get.back<void>();
    await tester.pumpAndSettle();
    expect(find.text('My habits'), findsOneWidget);
  });

  for (final rush in [false, true]) {
    testWidgets('Only one encouragement after reward, rush=$rush', (
      tester,
    ) async {
      RushMode.enabled.value = rush;
      addTearDown(() => RushMode.enabled.value = false);
      await HabitStore(box).addCustom(
        'Practice',
        'med',
        settings: {
          'challenge': {
            'goal': '',
            'minutes': 5,
            'affirmations': ['Ready', 'Focus'],
            'encouragements': ['First', 'Second', 'Third', 'Fourth', 'Fifth'],
          },
        },
      );
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open reward for Practice'));
      await tester.pumpAndSettle();
      expect(find.text('Ready'), findsOneWidget);
      await tester.tap(find.text('Start'));
      await tester.pump();
      await tester.pump(Duration(seconds: rush ? 90 : 420));
      expect(find.text('First'), findsNothing);
      await tester.tap(find.text('Continue to reward'));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Complete habit'));
      await tester.pump();
      for (final ms in [950, 500, 4500]) {
        await tester.pump(Duration(milliseconds: ms));
      }
      await tester.pump();
      expect(find.bySemanticsLabel('Complete habit'), findsNothing);
      await tester.tap(find.text('Start'));
      await tester.pump();
      for (final word in [
        'First',
        'Second',
        'Third',
        if (!rush) ...['Fourth', 'Fifth'],
      ]) {
        expect(find.text(word), findsOneWidget);
        expect(
          find.textContaining(RegExp('^(First|Second|Third|Fourth|Fifth)\$')),
          findsOneWidget,
        );
        await tester.pump(Duration(seconds: rush ? 10 : 4));
      }
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('My habits'), findsOneWidget);
    });
  }
  testWidgets('Closing during a reward cancels animation work', (tester) async {
    final c = Get.put(LottieController());
    final reward = c.reward();
    await tester.pump(const Duration(milliseconds: 100));
    await Get.delete<LottieController>();
    await tester.pump(const Duration(seconds: 1));
    await reward;
    expect(c.isClosed, isTrue);
    expect(tester.takeException(), isNull);
  });
}
