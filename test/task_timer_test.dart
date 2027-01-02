import 'package:drewardsystem/screens/challenge/view/challenge_page.dart';
import 'package:drewardsystem/screens/home/view/home_page.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import 'package:hive/hive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Affirmations pause before the first tick and resume in place', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChallengePage(
          name: 'Read',
          day: 1,
          plan: {
            'affirmations': ['Ready', 'Focus'],
            'cravingMinutes': 0.5,
          },
        ),
      ),
    );
    await tester.tap(find.text('Begin'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:30'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:28'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('00:28'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:27'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Zen restriction follows only running practice', (tester) async {
    const channel = MethodChannel('habit/zen');
    final calls = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'deadline') calls.add(call.arguments);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      const MaterialApp(
        home: ChallengePage(
          name: 'Read',
          day: 1,
          plan: {
            'minutes': 1,
            'affirmations': ['Ready'],
          },
        ),
      ),
    );
    await tester.tap(find.text('Begin'));
    await tester.pump(const Duration(minutes: 1));
    expect(calls, isEmpty);
    await tester.tap(find.text('Start task'));
    await tester.pump();
    expect(calls.single, isA<int>());
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(calls.last, isNull);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(calls.last, isA<int>());
    await tester.pump(const Duration(minutes: 1));
    expect(calls.last, isNull);
    await tester.pumpWidget(const SizedBox());
  });
  for (final expired in [false, true]) {
    testWidgets('Cold start restores practice, expired=$expired', (
      tester,
    ) async {
      final box = await Hive.openBox<Map>('restore', bytes: Uint8List(0));
      addTearDown(box.close);
      final store = HabitStore(box);
      await store.addCustom(
        'Read',
        'reading',
        settings: {
          'challenge': {
            'minutes': 5,
            'affirmations': ['Ready'],
          },
          'taskEnd': DateTime.now()
              .add(Duration(seconds: expired ? -10 : 45))
              .millisecondsSinceEpoch,
        },
      );
      await tester.pumpWidget(MaterialApp(home: TrackerPage(store: store)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Begin'), findsNothing);
      expect(
        find.text(expired ? 'Continue to reward' : '00:45'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(box.values.single['taskEnd'], isNull);
    });
  }
  testWidgets('Only a started task counts down through minimization', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChallengePage(
          name: 'Read',
          day: 1,
          plan: {
            'minutes': 1,
            'affirmations': ['Ready'],
          },
        ),
      ),
    );
    await tester.tap(find.text('Begin'));
    await tester.pump(const Duration(minutes: 2));
    expect(find.text('Start task'), findsOneWidget);
    await tester.tap(find.text('Start task'));
    await tester.pump();
    expect(find.text('01:00'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(minutes: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Continue to reward'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
