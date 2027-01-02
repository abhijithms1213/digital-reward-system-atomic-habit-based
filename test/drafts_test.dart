import 'dart:io';
import 'dart:typed_data';

import 'package:drewardsystem/screens/habit_form/view/add_habit_page.dart';
import 'package:drewardsystem/screens/drafts/view/drafts_page.dart';
import 'package:drewardsystem/screens/home/view/home_page.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('Device back exits a resumed draft from a later step', (
    tester,
  ) async {
    final store = HabitStore(
      await Hive.openBox<Map>('draft_back', bytes: Uint8List(0)),
    );
    addTearDown(store.box.close);
    await store.saveDraft({'name': 'Read', 'step': 3});
    await tester.pumpWidget(MaterialApp(home: DraftsPage(store: store)));
    await tap(tester, 'Read');
    expect(find.text('Choose your reward'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Drafts'), findsOneWidget);
    expect(find.byType(AddHabitPage), findsNothing);
    expect(store.draftIds, hasLength(1));
  });

  testWidgets('Save an unnamed draft, resume, update, and finish it once', (
    tester,
  ) async {
    final store = HabitStore(
      await Hive.openBox<Map>('draft_ui', bytes: Uint8List(0)),
    );
    addTearDown(store.box.close);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: TrackerPage(store: store)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add habit'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('Save draft')).dx,
      lessThan(tester.getCenter(find.text('Continue')).dx),
    );
    await tap(tester, 'Quit a habit');
    await tap(tester, 'Continue');
    await tap(tester, 'Save draft');
    expect(find.text('Drafts (1)'), findsOneWidget);
    expect(find.text('0 of 0 today'), findsOneWidget);
    expect(store.customCategories(), isEmpty);
    final id = store.draftIds.single;
    await tap(tester, 'Drafts (1)');
    await tap(tester, 'Untitled habit');
    expect(find.text('Name your habit'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Evening routine');
    await tap(tester, 'Continue');
    await tap(tester, 'Weekly goal');
    await tester.enterText(find.byType(TextField).first, '');
    await tap(tester, 'Save draft');
    expect(store.draftIds, [id]);
    expect(store.habitIds, isEmpty);
    await tap(tester, 'Evening routine');
    expect(find.text('How do you track it?'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      '',
    );
    await tap(tester, 'Continue');
    expect(
      find.text('Choose a weekly goal between 1 and 7 days.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).first, '3');
    await tap(tester, 'Continue');
    await tester.tap(find.byType(RewardChoice).at(1));
    await tester.pumpAndSettle();
    await tap(tester, 'Save draft');
    await tap(tester, 'Evening routine');
    expect(find.text('Choose your reward'), findsOneWidget);
    expect(
      tester.widget<RewardChoice>(find.byType(RewardChoice).at(1)).selected,
      isTrue,
    );
    await tap(tester, 'Continue');
    await tap(tester, 'Save habit');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('My habits'), findsOneWidget);
    expect(store.draftIds, isEmpty);
    expect(store.habitIds, [id]);
    expect(store.box.values.single['direction'], 'quit');
    expect(store.box.values.single['target'], 3);
    expect(store.box.values.single['baseMode'], 'Dev');
    expect(tester.takeException(), isNull);
  });

  test(
    'Draft choices survive reopening storage and remain separate from habits',
    () async {
      final dir = await Directory.systemTemp.createTemp('habit_drafts');
      var store = HabitStore(
        await Hive.openBox<Map>('draft_disk', path: dir.path),
      );
      try {
        final data = <String, dynamic>{
          'step': 4,
          'name': 'Read',
          'target': '4',
          'direction': 'build',
          'icon': 'book',
          'color': 0xffe76680,
          'repeat': 'weekly',
          'categories': ['Study', 'Custom category'],
          'reward': 'reading',
          'reminder': true,
          'reminderMinutes': 1234,
        };
        final id = await store.saveDraft(data);
        await store.box.close();
        store = HabitStore(
          await Hive.openBox<Map>('draft_disk', path: dir.path),
        );
        expect(store.draftIds, [id]);
        expect(store.habitIds, isEmpty);
        expect(store.customCategories(), isEmpty);
        expect(store.box.get(id)!['draftData'], data);
        await store.addCustom('Read', 'reading', draftId: id);
        expect(store.draftIds, isEmpty);
        expect(store.habitIds, [id]);
        await expectLater(
          store.addCustom('Read', 'reading', draftId: id),
          throwsStateError,
        );
        expect(store.box.length, 1);
      } finally {
        await store.box.close();
        await dir.delete(recursive: true);
      }
    },
  );
}
