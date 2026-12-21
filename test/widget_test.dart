import 'package:drewardsystem/main.dart';
import 'package:drewardsystem/screens/lottie/controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('Habit rewards ignore repeated taps and return to idle', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    final c = Get.find<LottieController>();
    await tester.tap(find.text('Complete habit'));
    await tester.pump();
    expect(c.busy.value, isTrue);
    await c.reward();
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 4500));
    expect(c.busy.value, isFalse);
    expect(c.habit.value, 0);
    await tester.tap(find.byTooltip('About'));
    await tester.pumpAndSettle();
    expect(find.text('Habit rewards'), findsOneWidget);
  });

  testWidgets('Mini tasks fit a narrow screen and reset after five rewards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MyApp());
    final c = Get.find<LottieController>();
    c.select(c.categories.last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    for (var i = 1; i <= 5; i++) {
      await tester.tap(find.text('Complete task $i/5'));
      await c.reward();
      expect(c.step.value, i);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 850));
    }
    await tester.tap(find.text('Reset tasks'));
    await tester.pump();
    expect(c.step.value, 0);
    expect(c.celebration.value, 0);
    await tester.tap(find.text('Complete task 1/5'));
    c.select(c.categories.first);
    expect(c.selected.value.isMini, isTrue);
    await tester.pump(const Duration(seconds: 1));
    c.select(c.categories.first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(c.step.value, 0);
    expect(find.text('Complete habit'), findsOneWidget);
  });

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
