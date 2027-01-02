import 'package:get/get.dart' show GetBuilder;
import 'package:flutter/material.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import 'package:drewardsystem/screens/review/viewmodel/review_controller.dart';
import 'package:drewardsystem/screens/review/model/review_item.dart';

export 'package:drewardsystem/screens/review/viewmodel/review_controller.dart'
    show scheduleReviews;

export 'package:drewardsystem/screens/review/model/review_data.dart';

/// Development switch: when enabled, opening the review habit's Goto action
/// clears its saved check-ins so the review flow can be tested repeatedly.
const bool testIs = false;

Future<void> reviewSettings(
  BuildContext context,
  HabitStore store,
  int id,
) async {
  final model = ReviewSettingsModel(store, id);
  final save = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (ctx, update) => AlertDialog(
        scrollable: true,
        title: const Text('Daily review'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Two check-ins complete one day.'),
            for (var i = 0; i < 2; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Reminder ${i + 1}'),
                trailing: Text(
                  TimeOfDay(
                    hour: model.times[i] ~/ 60,
                    minute: model.times[i] % 60,
                  ).format(ctx),
                ),
                onTap: () async {
                  final time = await showTimePicker(
                    context: ctx,
                    initialTime: TimeOfDay(
                      hour: model.times[i] ~/ 60,
                      minute: model.times[i] % 60,
                    ),
                  );
                  if (time != null && ctx.mounted) {
                    update(() => model.times[i] = time.hour * 60 + time.minute);
                  }
                },
              ),
            const Text('Review duration'),
            Wrap(
              spacing: 6,
              children: [
                for (final s in ReviewSettingsModel.durations)
                  ChoiceChip(
                    label: Text(s == 60 ? '1 min' : '$s sec'),
                    selected: model.seconds == s,
                    onSelected: (_) => update(() => model.seconds = s),
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (save != true) return;
  final ok = await model.save();
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Review settings saved'
              : 'Saved, but reminders could not be scheduled. Check notification permissions.',
        ),
      ),
    );
  }
}

class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key, required this.store, required this.id});
  final HabitStore store;
  final int id;
  @override
  Widget build(BuildContext context) => GetBuilder<ReviewController>(
    global: false,
    dispose: (state) => state.controller?.onDelete(),
    init: ReviewController(
      store,
      id,
      () => context.mounted && ModalRoute.of(context)?.isCurrent == true,
      () => Navigator.pop(context, true),
    ),
    builder: (controller) => Scaffold(
      appBar: AppBar(title: const Text('Review your habits')),
      body: SafeArea(
        child: Column(
          children: [
            Text(
              '${controller.left} seconds left',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final item in controller.items) card(context, item),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget card(BuildContext context, ReviewItem item) {
    final (:name, :goal, :cue) = item;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleLarge),
            if (goal.isNotEmpty) Text('Goal · $goal'),
            if (cue.isNotEmpty) Text('Habit stacking · $cue'),
          ],
        ),
      ),
    );
  }
}
