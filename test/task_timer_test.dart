import 'package:drewardsystem/screens/tracker/challenge_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
