import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../lottie/controller.dart';
import 'store.dart';

class TrackerPage extends StatefulWidget {
  const TrackerPage({super.key, this.store, this.mode});
  final HabitStore? store;
  final String? mode;

  @override
  State<TrackerPage> createState() => _TrackerPageState();
}

class _TrackerPageState extends State<TrackerPage> {
  late Future<HabitStore> database = widget.store == null
      ? HabitStore.open()
      : Future.value(widget.store);
  DateTime? week;
  bool monthView = false;
  Timer? midnight;
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: refresh);
    scheduleRefresh();
  }

  void scheduleRefresh() {
    midnight?.cancel();
    final now = DateTime.now();
    midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      refresh,
    );
  }

  void refresh() {
    setState(() {});
    scheduleRefresh();
  }

  @override
  void dispose() {
    midnight?.cancel();
    lifecycle.dispose();
    super.dispose();
  }

  Future<void> save(Future<void> Function() write) async {
    try {
      await write();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save your changes. Please try again.'),
          ),
        );
      }
    }
    if (mounted) setState(() {});
    if (widget.mode != null && Get.isRegistered<LottieController>()) {
      unawaited(Get.find<LottieController>().refreshProgress());
    }
  }

  Future<void> edit(HabitStore store, [int? id]) async {
    final key = GlobalKey<FormState>();
    final row = id == null ? null : store.box.get(id);
    var name = row?['name'] as String? ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (dialog) {
        void submit() {
          if (key.currentState!.validate()) Navigator.pop(dialog, name.trim());
        }

        return AlertDialog(
          title: Text(id == null ? 'New habit' : 'Rename habit'),
          content: Form(
            key: key,
            child: TextFormField(
              initialValue: name,
              autofocus: true,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Habit name',
                hintText: 'Read for 10 minutes',
              ),
              onChanged: (value) => name = value,
              onFieldSubmitted: (_) => submit(),
              validator: (value) {
                final text = value!.trim().toLowerCase();
                if (text.isEmpty) return 'Enter a habit name';
                for (final other in store.box.keys) {
                  if (other != id &&
                      store.box.get(other)!['name'].toString().toLowerCase() ==
                          text) {
                    return 'This habit already exists';
                  }
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: const Text('Save')),
          ],
        );
      },
    );
    if (result == null || !mounted) return;
    await save(() async {
      if (id == null) {
        await store.add(result);
      } else {
        await store.box.put(id, {...row!, 'name': result});
      }
    });
  }

  Future<void> remove(HabitStore store, int id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Delete “$name”?'),
        content: const Text('This also deletes all check-ins for this habit.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await save(() => store.box.delete(id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Habit tracker'),
      ),
      body: SafeArea(
        child: FutureBuilder<HabitStore>(
          future: database,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(() => database = HabitStore.open()),
                  child: const Text('Could not open habits. Retry'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return tracker(snapshot.requireData);
          },
        ),
      ),
    );
  }

  Widget tracker(HabitStore store) {
    if (widget.mode != null) return focusedTracker(store);

    final today = DateUtils.dateOnly(DateTime.now());
    final current = DateUtils.addDaysToDate(today, 1 - today.weekday);
    final start = week ?? current;
    final days = List.generate(7, (i) => DateUtils.addDaysToDate(start, i));
    final dates = MaterialLocalizations.of(context);
    final ids = store.box.keys.cast<int>().toList();
    final completed = ids
        .where(
          (id) => store.box.get(id)!['days'].contains(HabitStore.dayKey(today)),
        )
        .length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$completed of ${ids.length} today',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              FilledButton.icon(
                onPressed: () => edit(store),
                icon: const Icon(Icons.add),
                label: const Text('Add habit'),
              ),
            ],
          ),
        ),
        Row(
          children: [
            IconButton(
              tooltip: 'Previous week',
              onPressed: () =>
                  setState(() => week = DateUtils.addDaysToDate(start, -7)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: TextButton(
                onPressed: () => setState(() => week = null),
                child: Text(
                  '${dates.formatShortDate(start)} – ${dates.formatShortDate(days.last)}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next week',
              onPressed: start.isBefore(current)
                  ? () =>
                        setState(() => week = DateUtils.addDaysToDate(start, 7))
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Expanded(
          child: ids.isEmpty
              ? const Center(
                  child: Text('Add your first habit to start tracking.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: ids.length,
                  itemBuilder: (context, index) {
                    final id = ids[index];
                    final row = store.box.get(id)!;
                    final name = row['name'] as String;
                    final checked = Set<String>.from(row['days']);
                    return Card(
                      key: ValueKey(id),
                      elevation: 0,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    row['mode'] != null && row['mode'] != name
                                        ? "$name (${row['mode']})"
                                        : name,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (action) => action == 'Rename'
                                      ? edit(store, id)
                                      : remove(store, id, name),
                                  itemBuilder: (_) => [
                                    for (final action in [
                                      'Rename',
                                      if (row['mode'] == null) 'Delete',
                                    ])
                                      PopupMenuItem(
                                        value: action,
                                        child: Text(action),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                for (final day in days)
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(
                                          dates.narrowWeekdays[day.weekday % 7],
                                        ),
                                        Text(
                                          '${day.day}',
                                          style: TextStyle(
                                            fontWeight: day == today
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            color: day == today
                                                ? Theme.of(
                                                    context,
                                                  ).colorScheme.primary
                                                : null,
                                          ),
                                        ),
                                        Checkbox(
                                          semanticLabel:
                                              '$name ${HabitStore.dayKey(day)}',
                                          value: checked.contains(
                                            HabitStore.dayKey(day),
                                          ),
                                          onChanged: day.isAfter(today)
                                              ? null
                                              : (value) => save(
                                                  () => store.check(
                                                    id,
                                                    day,
                                                    value!,
                                                  ),
                                                ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget focusedTracker(HabitStore store) {
    final mode = widget.mode!;
    final today = DateUtils.dateOnly(DateTime.now());
    int? id;
    for (final key in store.box.keys.cast<int>()) {
      if (store.box.get(key)!['mode'] == mode) {
        id = key;
        break;
      }
    }
    if (id == null) {
      return const Center(child: Text('This habit is not available yet.'));
    }
    final habitId = id;
    final row = store.box.get(habitId)!;
    final name = row['name'] as String? ?? mode;
    final checked = Set<String>.from(row['days'] as List? ?? const []);
    final weekStart = DateUtils.addDaysToDate(today, 1 - today.weekday);
    final monthStart = DateTime(today.year, today.month, 1);
    final monthEnd = DateTime(today.year, today.month + 1, 0);
    final days = monthView
        ? List.generate(
            monthEnd.day,
            (index) => DateUtils.addDaysToDate(monthStart, index),
          )
        : List.generate(
            7,
            (index) => DateUtils.addDaysToDate(weekStart, index),
          );
    final streak = store.streakForMode(mode, today);
    final dates = MaterialLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 3),
                    Text(
                      '🔥 $streak day streak',
                      style: TextStyle(
                        color: Colors.orange.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                store.isDoneToday(mode, today)
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: store.isDoneToday(mode, today)
                    ? const Color(0xff2e9d50)
                    : Colors.black26,
                size: 30,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('1 week')),
              ButtonSegment(value: true, label: Text('1 month')),
            ],
            selected: {monthView},
            onSelectionChanged: (value) =>
                setState(() => monthView = value.first),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(
            monthView
                ? '${dates.formatShortDate(days.first)} – ${dates.formatShortDate(days.last)}'
                : 'Monday – Sunday',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: .78,
            ),
            itemBuilder: (context, index) {
              final day = days[index];
              final done = checked.contains(HabitStore.dayKey(day));
              final future = day.isAfter(today);
              return Column(
                children: [
                  Text(
                    dates.narrowWeekdays[day.weekday % 7],
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: future
                          ? null
                          : () => save(() => store.check(habitId, day, !done)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: done
                              ? const Color(0xff65d99a)
                              : const Color(0xfff0f3f1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: day == today
                                ? const Color(0xff2e9d50)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: done
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 19,
                                )
                              : Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: future
                                        ? Colors.black26
                                        : Colors.black54,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
