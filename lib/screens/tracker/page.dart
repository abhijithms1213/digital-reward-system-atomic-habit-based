import 'dart:async';
import 'package:flutter/material.dart';
import 'store.dart';

class TrackerPage extends StatefulWidget {
  const TrackerPage({super.key, this.store});
  final HabitStore? store;

  @override
  State<TrackerPage> createState() => _TrackerPageState();
}

class _TrackerPageState extends State<TrackerPage> {
  late Future<HabitStore> database = widget.store == null
      ? HabitStore.open()
      : Future.value(widget.store);
  DateTime? week;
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
}
