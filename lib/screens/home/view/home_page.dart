import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:drewardsystem/screens/lottie/viewmodel/lottie_controller.dart';
import 'package:drewardsystem/screens/lottie/model/habit_models.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import 'package:drewardsystem/screens/habit_form/view/add_habit_page.dart';
import 'package:drewardsystem/screens/home/view/widgets/habit_tile.dart';
import 'package:drewardsystem/screens/home/viewmodel/home_controller.dart';
import 'package:drewardsystem/screens/drafts/view/drafts_page.dart';
import 'package:drewardsystem/screens/review/view/review_page.dart';
import 'package:drewardsystem/screens/benefits/view/benefits_page.dart';
import 'package:drewardsystem/screens/settings/view/settings_page.dart';
import 'package:drewardsystem/screens/challenge/view/challenge_page.dart';
import 'package:drewardsystem/screens/tracker/rush_mode.dart';
import '../../habit_settings/view/habit_settings.dart';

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
  final home = HomeController();
  bool monthView = false;
  int navIndex = 0;
  Timer? midnight;
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: refresh);
    scheduleRefresh();
    if (widget.mode == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final HabitStore store;
        try {
          store = await database;
        } catch (_) {
          return; // The home page provides a retry action.
        }
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        for (final id in store.habitIds) {
          final row = store.box.get(id)!;
          if (row['taskEnd'] is int && row['challenge'] is Map) {
            RushMode.enabled.value = row['taskRush'] == true;
            await openReward(store, id);
            break;
          }
        }
      });
    }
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

  Future<void> openCreation(
    HabitStore store, {
    int? draftId,
    int? editId,
  }) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) =>
            AddHabitPage(store: store, draftId: draftId, editId: editId),
      ),
    );
    if (mounted) setState(() {});
    if (mounted && result == 'challenge') {
      await ensureReview(store);
    } else if (mounted && result == 'draft') {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Habit saved as draft')));
    } else if (mounted && result == 'completed') {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Habit added successfully')));
    }
    if (Get.isRegistered<LottieController>()) {
      await Get.find<LottieController>().reloadCustomCategories();
    }
  }

  Future<void> ensureReview(HabitStore store) async {
    final messenger = ScaffoldMessenger.of(context);
    if (store.habitIds.any((id) => store.box.get(id)?['mode'] == reviewMode)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Habit added successfully')),
      );
      return;
    }
    const times = [540, 1260];
    await store.box.add({
      'mode': reviewMode,
      'name': 'Review your habits',
      'days': <String>[],
      'times': times,
      'seconds': 30,
      'target': 2,
      'kind': 'review',
      'color': 0xffb78617,
    });
    if (!mounted) return;
    setState(() {});
    messenger.showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xffffd166),
        content: Text(
          'Habit added! We also created “Review your habits” for two daily check-ins.',
          style: TextStyle(color: Colors.black87),
        ),
      ),
    );
    final ok = await scheduleReviews(times);
    if (!ok && mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not schedule reminders. Check notification permissions and save review settings again.',
          ),
        ),
      );
    }
  }

  Future<void> edit(HabitStore store, [int? id]) async {
    if (id == null) {
      await openCreation(store);
      return;
    }
    if (store.box.get(id)?['mode'] == reviewMode) {
      return reviewSettings(context, store, id);
    }
    await openCreation(store, editId: id);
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
    if (confirmed == true && mounted) await save(() => store.delete(id));
  }

  Widget _bottomDock() {
    const green = Color(0xff00b96b);
    const ink = Color(0xff082b20);
    const labels = ['Habits', 'Benefits', 'Settings'];
    const icons = [
      Icons.check_circle_rounded,
      Icons.view_agenda_rounded,
      Icons.settings_rounded,
    ];
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Row(
        children: [
          Expanded(
            child: Center(
              heightFactor: 1,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 224),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(
                    color: green.withValues(alpha: .5),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: green.withValues(alpha: .16),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        flex: i == navIndex ? 2 : 1,
                        child: Semantics(
                          selected: i == navIndex,
                          button: true,
                          child: Tooltip(
                            message: labels[i],
                            excludeFromSemantics: i == navIndex,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              height: 48,
                              decoration: BoxDecoration(
                                color: i == navIndex
                                    ? green
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  if (i == navIndex)
                                    BoxShadow(
                                      color: green.withValues(alpha: .3),
                                      blurRadius: 10,
                                    ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  customBorder: const StadiumBorder(),
                                  onTap: () => setState(() => navIndex = i),
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            icons[i],
                                            size: 21,
                                            color: i == navIndex
                                                ? ink
                                                : Colors.blueGrey.shade600,
                                          ),
                                          if (i == navIndex) ...[
                                            const SizedBox(width: 6),
                                            Text(
                                              labels[i],
                                              style: const TextStyle(
                                                color: ink,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox.square(
            dimension: 54,
            child: navIndex != 0
                ? null
                : FutureBuilder<HabitStore>(
                    future: database,
                    builder: (_, snapshot) => snapshot.hasData
                        ? FloatingActionButton(
                            tooltip: 'Add habit',
                            backgroundColor: green,
                            foregroundColor: ink,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            onPressed: () => edit(snapshot.requireData),
                            child: const Icon(Icons.add_rounded, size: 28),
                          )
                        : const SizedBox.shrink(),
                  ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: navIndex == 0
          ? AppBar(
              backgroundColor: Colors.white,
              title: Text(
                widget.mode == null ? 'My habits' : 'Habit tracker',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              surfaceTintColor: Colors.transparent,
              actions: widget.mode == null
                  ? [
                      const Text('QuickMode', style: TextStyle(fontSize: 12)),
                      ValueListenableBuilder<bool>(
                        valueListenable: RushMode.enabled,
                        builder: (_, value, __) => Switch(
                          value: value,
                          onChanged: (enabled) =>
                              RushMode.enabled.value = enabled,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ]
                  : null,
            )
          : null,
      bottomNavigationBar: widget.mode == null ? _bottomDock() : null,
      body: navIndex == 2
          ? const SettingsPage()
          : SafeArea(
              child: FutureBuilder<HabitStore>(
                future: database,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: TextButton(
                        onPressed: () =>
                            setState(() => database = HabitStore.open()),
                        child: const Text('Could not open habits. Retry'),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (navIndex == 1) {
                    return BenefitsPage(store: snapshot.requireData);
                  }
                  return tracker(snapshot.requireData);
                },
              ),
            ),
    );
  }

  Future<void> openReward(HabitStore store, int id) async {
    var row = store.box.get(id)!;
    if (row['challenge'] case final Map plan) {
      final count = (row['days'] as List).length;
      if (count < 90 && !store.isDoneToday(row['mode'])) {
        Future<void> progressWrite = Future.value();
        Future<void> saveTask(DateTime? end) async {
          await progressWrite;
          final current = store.box.get(id);
          if (current == null) return;
          final updated = Map.of(current);
          if (end == null) {
            updated.remove('taskEnd');
            updated.remove('taskRush');
            updated.remove('challengeState');
          } else {
            updated['taskEnd'] = end.millisecondsSinceEpoch;
            updated['taskRush'] = RushMode.enabled.value;
          }
          await store.box.put(id, updated);
        }

        Future<void> saveProgress(int elapsed, bool practiceStarted) async {
          progressWrite = progressWrite.then((_) async {
            final current = store.box.get(id);
            if (current == null) return;
            await store.box.put(id, {
              ...current,
              'challengeState': {
                'elapsed': elapsed,
                'practiceStarted': practiceStarted,
              },
            });
          });
          await progressWrite;
        }

        final savedState = row['challengeState'] as Map?;

        final finished = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ChallengePage(
              name: row['name'],
              plan: plan,
              day: count + 1,
              zenPackages: List<String>.from(
                row['zenApps'] as List? ?? const [],
              ),
              restoredEnd: row['taskEnd'] is int
                  ? DateTime.fromMillisecondsSinceEpoch(row['taskEnd'])
                  : null,
              onDeadline: (end) => save(() => saveTask(end)),
              initialElapsed: (savedState?['elapsed'] as num?)?.toInt() ?? 0,
              initialPracticeStarted: savedState?['practiceStarted'] == true,
              backgroundPath: row['backgroundPath'] as String?,
              backgroundAffirmations: row['backgroundAffirmations'] == true,
              previewBackground: !row.containsKey('backgroundPath'),
              taskMusicPath: row['taskMusicPath'] as String?,
              musicPath:
                  (row['affirmationMusicPath'] ?? row['musicPath']) as String?,
              onProgress: (elapsed, practiceStarted) =>
                  saveProgress(elapsed, practiceStarted),
            ),
          ),
        );
        if (mounted &&
            finished == true &&
            store.box.get(id)?['taskEnd'] != null) {
          await save(() => saveTask(null));
        }
        if (!mounted || finished != true) return;
      }
    }
    if (row['mode'] == null) {
      // Link older habits to a reward without losing their check-in history.
      try {
        await store.box.put(id, {
          ...row,
          'mode': 'custom:legacy:$id',
          'custom': true,
          'baseMode': Categories.defaults.first.modeName,
          'lottieResource': Categories.defaults.first.lottieResource,
        });
        row = store.box.get(id)!;
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open this reward. Please try again.'),
            ),
          );
        }
        return;
      }
    }
    if (!mounted) return;
    final mode = row['mode'] as String?;
    final category = row['custom'] == true
        ? store.customCategories().firstWhere((item) => item.modeName == mode)
        : Categories.defaults.firstWhere(
            (item) => item.modeName == mode,
            orElse: () => Categories.defaults.first,
          );
    await Get.toNamed(
      '/reward',
      arguments: {
        'category': category,
        if (row['challenge'] is Map) 'challenge': row['challenge'],
      },
    );
    if (mounted) setState(() {});
  }

  Future<void> gotoHabit(HabitStore store, int id, String name) async {
    final row = store.box.get(id);
    if (row != null && row['mode'] == reviewMode) {
      if (testIs) {
        await store.box.put(id, {
          ...row,
          'days': <String>[],
          'amounts': <String, dynamic>{},
        });
      }
      if (!mounted) return;
      final reviewRow = store.box.get(id)!;
      if (reviewsToday(reviewRow) >= 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Both reviews are complete for today.')),
        );
        return;
      }
      final finished = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ReviewPage(store: store, id: id),
        ),
      );
      if (finished != true || !mounted) return;
      final count = reviewsToday(store.box.get(id)!) + 1;
      if (count > 2) return;
      await store.logAmount(id, DateTime.now(), count.toDouble());
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count == 2
                ? '2/2 · Daily review complete!'
                : '1/2 · One more review today.',
          ),
        ),
      );
      return;
    }
    final done =
        row != null &&
        (row['days'] as List? ?? const []).contains(
          HabitStore.dayKey(DateTime.now()),
        );
    if (done) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Restart today’s habit?'),
          content: Text(
            'This clears today’s completed progress and restarts $name from the beginning.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Restart'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await store.check(id, DateTime.now(), false);
      await store.box.put(id, {
        ...store.box.get(id)!,
        'challengeState': null,
        'taskEnd': null,
        'taskRush': null,
      });
      if (mounted) setState(() {});
    }
    if (mounted) await openReward(store, id);
  }

  Future<void> resetHabitState(HabitStore store, int id, String name) async {
    final row = store.box.get(id);
    if (row == null) return;
    final hasState =
        (row['mode'] == reviewMode && reviewsToday(row) > 0) ||
        row['challengeState'] != null ||
        row['taskEnd'] != null ||
        store.isDoneToday(row['mode']);
    if (!hasState) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There is no habit state to reset.')),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Reset habit state?'),
        content: Text(
          'Clear today’s progress and restart $name from the beginning?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await store.check(id, DateTime.now(), false);
    await store.box.put(id, {
      ...store.box.get(id)!,
      'challengeState': null,
      'taskEnd': null,
      'taskRush': null,
    });
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Habit state reset.')));
    }
  }

  Widget tracker(HabitStore store) {
    if (widget.mode != null) return focusedTracker(store);

    final snapshot = home.load(store);
    final ids = snapshot.ids;
    final completed = snapshot.completed;
    final days = snapshot.days;
    final start = days.first;
    final current = snapshot.current;
    final dates = MaterialLocalizations.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                '$completed of ${ids.length} today',
                style: const TextStyle(color: Colors.black54),
              ),
              const Chip(
                avatar: Icon(Icons.grid_view_rounded, size: 16),
                label: Text('All habits'),
                side: BorderSide.none,
              ),
              if (snapshot.drafts > 0)
                TextButton.icon(
                  onPressed: () async {
                    final result = await Navigator.of(context).push<String>(
                      MaterialPageRoute(
                        builder: (_) => DraftsPage(store: store),
                      ),
                    );
                    if (mounted && result == 'challenge') {
                      await ensureReview(store);
                    }
                    if (mounted) setState(() {});
                  },
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: Text('Drafts (${snapshot.drafts})'),
                ),
            ],
          ),
        ),
        Row(
          children: [
            IconButton(
              tooltip: 'Previous week',
              onPressed: () => setState(() => home.moveWeek(start, -1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: TextButton(
                onPressed: () => setState(home.showToday),
                child: Text(
                  '${dates.formatShortDate(start)} – ${dates.formatShortDate(days.last)}',
                  style: const TextStyle(color: Colors.black54),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next week',
              onPressed: start.isBefore(current)
                  ? () => setState(() => home.moveWeek(start, 1))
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
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: ids.length,
                  itemBuilder: (context, index) {
                    final id = ids[index];
                    final model = snapshot.tile(store, index);
                    return HabitTile(
                      key: ValueKey(id),
                      model: model,
                      index: index,
                      open: () => gotoHabit(store, id, model.name),
                      reset: () => resetHabitState(store, id, model.name),
                      edit: () => edit(store, id),
                      settings: () => showHabitSettings(context, store, id),
                      remove: () => remove(store, id, model.name),
                      logProgress: () => logProgress(store, id, snapshot.today),
                      check: (day, value) =>
                          save(() => store.check(id, day, value)),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> logProgress(HabitStore store, int id, DateTime day) async {
    final row = store.box.get(id)!;
    var value = '${row['amounts']?[HabitStore.dayKey(day)] ?? 0}';
    final form = GlobalKey<FormState>();
    final amount = await showDialog<double>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(row['name'] as String),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Today’s total (${row['unit']})',
            ),
            onChanged: (text) => value = text,
            validator: (text) {
              final parsed = double.tryParse(text ?? '');
              return parsed == null || !parsed.isFinite || parsed < 0
                  ? 'Enter a valid amount'
                  : null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialog, double.parse(value));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (amount != null && mounted) {
      await save(() => store.logAmount(id, day, amount));
    }
  }

  Widget focusedTracker(HabitStore store) {
    final mode = widget.mode!;
    final today = DateUtils.dateOnly(DateTime.now());
    int? id;
    for (final key in store.habitIds) {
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
