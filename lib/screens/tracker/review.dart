import 'dart:async';
import 'package:flutter/material.dart';
import 'store.dart';
import 'reminders.dart';

const reviewMode = 'daily-review';

/// Development switch: when enabled, opening the review habit's Goto action
/// clears its saved check-ins so the review flow can be tested repeatedly.
const bool testIs = false;
int reviewsToday(Map row) =>
    (row['amounts']?[HabitStore.dayKey(DateTime.now())] as num?)?.toInt() ?? 0;

Future<bool> scheduleReviews(List<int> times) async {
  final reminders = HabitReminders.instance;
  if (!reminders.supported) return true;
  try {
    if (!await reminders.requestPermission()) return false;
    for (var i = 0; i < 2; i++) {
      await reminders.schedule(2147483640 + i, 'Review your habits', times[i]);
    }
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> reviewSettings(
  BuildContext context,
  HabitStore store,
  int id,
) async {
  final row = store.box.get(id)!;
  final times = List<int>.from(row['times']);
  var seconds = row['seconds'] as int;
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
                    hour: times[i] ~/ 60,
                    minute: times[i] % 60,
                  ).format(ctx),
                ),
                onTap: () async {
                  final time = await showTimePicker(
                    context: ctx,
                    initialTime: TimeOfDay(
                      hour: times[i] ~/ 60,
                      minute: times[i] % 60,
                    ),
                  );
                  if (time != null && ctx.mounted) {
                    update(() => times[i] = time.hour * 60 + time.minute);
                  }
                },
              ),
            const Text('Review duration'),
            Wrap(
              spacing: 6,
              children: [
                for (final s in [10, 30, 60])
                  ChoiceChip(
                    label: Text(s == 60 ? '1 min' : '$s sec'),
                    selected: seconds == s,
                    onSelected: (_) => update(() => seconds = s),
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
  await store.box.put(id, {...row, 'times': times, 'seconds': seconds});
  final ok = await scheduleReviews(times);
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

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.store, required this.id});
  final HabitStore store;
  final int id;
  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  late int left = widget.store.box.get(widget.id)!['seconds'];
  late final lifecycle = AppLifecycleListener(
    onStateChange: (state) => active = state == AppLifecycleState.resumed,
  );
  bool active = true;
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    lifecycle;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!active || ModalRoute.of(context)?.isCurrent != true) return;
      if (--left == 0) {
        t.cancel();
        Navigator.pop(context, true);
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    timer.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Review your habits')),
      body: SafeArea(
        child: Column(
          children: [
            Text(
              '$left seconds left',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final id in store.habitIds)
                    if (id != widget.id) card(store.box.get(id)!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget card(Map row) {
    final goal = (row['challenge']?['goal'] ?? row['goal'] ?? '')
        .toString()
        .trim();
    final cue = (row['habitStacking'] ?? '').toString().trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(row['name'], style: Theme.of(context).textTheme.titleLarge),
            if (goal.isNotEmpty) Text('Goal · $goal'),
            if (cue.isNotEmpty) Text('Habit stacking · $cue'),
          ],
        ),
      ),
    );
  }
}
