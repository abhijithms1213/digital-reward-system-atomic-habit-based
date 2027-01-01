import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../lottie/controller.dart';
import '../lottie/model/habit_models.dart';
import 'store.dart';
import 'add_habit_page.dart';
import 'habit_style.dart';
import 'drafts_page.dart';
import 'review.dart';
import '../settings/page.dart';
import 'challenge_page.dart';
import 'rush_mode.dart';
import 'zen_mode.dart';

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

  Future<void> zenSettings(HabitStore store, int id) async {
    final row = store.box.get(id);
    final selected = <String>{
      ...List<String>.from(row?['zenApps'] as List? ?? const []),
    };
    final appsFuture = () async {
      final apps = await ZenMode.installedApps();
      // Keep the loading state visible briefly so the transition is clear.
      await Future<void>.delayed(const Duration(milliseconds: 250));
      return apps;
    }();
    final icons = <String, Future<Uint8List?>>{};
    var searchQuery = '';
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Zen mode apps'),
          content: FutureBuilder<List<Map<String, String>>>(
            future: appsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SizedBox(
                  width: 120,
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final apps = snapshot.data ?? const <Map<String, String>>[];
              if (apps.isEmpty) {
                return const Text(
                  'Could not load apps. Close this dialog and reopen Zen settings to try again.',
                );
              }
              final query = searchQuery.trim().toLowerCase();
              final filtered = query.isEmpty
                  ? apps
                  : apps.where((app) {
                      return (app['label'] ?? '').toLowerCase().contains(
                            query,
                          ) ||
                          (app['package'] ?? '').toLowerCase().contains(query);
                    }).toList();
              return SizedBox(
                width: 420,
                height: MediaQuery.sizeOf(context).height * .55,
                child: Column(
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Search apps',
                        prefixIcon: Icon(Icons.search),
                        isDense: true,
                      ),
                      onChanged: (value) => setDialogState(() {
                        searchQuery = value;
                      }),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(child: Text('No apps found'))
                          : ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (_, index) {
                                final app = filtered[index];
                                return CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(app['label']!),
                                  subtitle: Text(
                                    app['package']!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  secondary: SizedBox.square(
                                    dimension: 36,
                                    child: FutureBuilder<Uint8List?>(
                                      future: icons.putIfAbsent(
                                        app['package']!,
                                        () => ZenMode.icon(app['package']!),
                                      ),
                                      builder: (_, snapshot) {
                                        const fallback = Icon(
                                          Icons.apps_rounded,
                                        );
                                        final bytes = snapshot.data;
                                        if (bytes == null) return fallback;
                                        return Image.memory(
                                          bytes,
                                          errorBuilder: (_, _, _) => fallback,
                                        );
                                      },
                                    ),
                                  ),
                                  value: selected.contains(app['package']),
                                  onChanged: (value) => setDialogState(() {
                                    value == true
                                        ? selected.add(app['package']!)
                                        : selected.remove(app['package']!);
                                  }),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FutureBuilder<List<Map<String, String>>>(
              future: appsFuture,
              builder: (_, snapshot) => FilledButton(
                onPressed:
                    snapshot.connectionState == ConnectionState.done &&
                        (snapshot.data?.isNotEmpty ?? false)
                    ? () async {
                        await store.box.put(id, {
                          ...row!,
                          'zenApps': selected.toList(),
                        });
                        if (dialog.mounted) Navigator.pop(dialog);
                      }
                    : null,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> additionalSettings(HabitStore store, int id) async {
    final row = store.box.get(id);
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.wallpaper),
              title: const Text('Task background'),
              subtitle: Text(
                row?['backgroundName'] ?? 'Add image',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => Navigator.pop(sheet, 'image'),
              trailing: row?['backgroundPath'] == null
                  ? null
                  : TextButton(
                      onPressed: () => Navigator.pop(sheet, 'clearImage'),
                      child: const Text('Reset'),
                    ),
            ),
            if (ZenMode.supported)
              ListTile(
                leading: const Icon(Icons.spa_outlined),
                title: const Text('Zen mode'),
                onTap: () => Navigator.pop(sheet, 'zen'),
              ),
            ListTile(
              leading: const Icon(Icons.music_note),
              title: const Text('Affirmation music'),
              subtitle: Text(row?['affirmationMusicName'] ?? 'Default music'),
              onTap: () => Navigator.pop(sheet, 'affirmationMusic'),
              trailing: TextButton(
                onPressed: () => Navigator.pop(sheet, 'resetAffirmationMusic'),
                child: const Text('Reset'),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.music_note),
              title: const Text('Task music'),
              subtitle: Text(row?['taskMusicName'] ?? 'Silent by default'),
              onTap: () => Navigator.pop(sheet, 'taskMusic'),
              trailing: TextButton(
                onPressed: () => Navigator.pop(sheet, 'resetTaskMusic'),
                child: const Text('Reset'),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.music_note),
              title: const Text('Encouragement music'),
              subtitle: Text(row?['encouragementMusicName'] ?? 'Default music'),
              onTap: () => Navigator.pop(sheet, 'encouragementMusic'),
              trailing: TextButton(
                onPressed: () =>
                    Navigator.pop(sheet, 'resetEncouragementMusic'),
                child: const Text('Reset'),
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'zen') {
      await zenSettings(store, id);
      return;
    }
    if (choice == 'image' || choice == 'clearImage') {
      try {
        final reset = choice == 'clearImage';
        PlatformFile? picked;
        if (!reset) {
          final files = await FilePicker.pickFiles(type: FileType.image);
          if (!mounted || files.isEmpty) return;
          picked = files.single;
        }
        final source = picked == null ? null : File(picked.path!);
        var useForAffirmations = row?['backgroundAffirmations'] == true;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              title: Text(
                reset ? 'Reset task background?' : 'Preview task background',
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (source != null)
                    SizedBox(
                      width: 280,
                      height: 340,
                      child: Image.file(
                        source,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Center(child: Text('Cannot open image')),
                      ),
                    ),
                  if (!reset)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Use for affirmations'),
                      value: useForAffirmations,
                      onChanged: (value) => setDialogState(
                        () => useForAffirmations = value == true,
                      ),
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
                  child: Text(reset ? 'Reset' : 'Confirm'),
                ),
              ],
            ),
          ),
        );
        if (confirmed != true) return;
        final dir = await getApplicationSupportDirectory();
        File? copy;
        if (source != null) {
          final decoded = await decodeImageFromList(await source.readAsBytes());
          decoded.dispose();
          copy = await source.copy(
            '${dir.path}/background-$id-${DateTime.now().microsecondsSinceEpoch}',
          );
        }
        final current = store.box.get(id);
        if (current == null) return;
        await store.box.put(id, {
          ...current,
          'backgroundPath': copy?.path,
          'backgroundName': picked?.name,
          'backgroundAffirmations': reset ? false : useForAffirmations,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                reset ? 'Task background reset' : 'Task background saved',
              ),
            ),
          );
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not update the task background.'),
            ),
          );
        }
      }
      return;
    }
    final musicKey = choice == 'taskMusic' || choice == 'resetTaskMusic'
        ? 'taskMusic'
        : choice == 'affirmationMusic' || choice == 'resetAffirmationMusic'
        ? 'affirmationMusic'
        : 'encouragementMusic';
    if (choice.startsWith('reset')) {
      if (row != null) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: const Text('Reset music?'),
            content: Text(
              'Reset ${musicKey == 'affirmationMusic' ? 'affirmation' : 'encouragement'} music to the default?',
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
        await store.box.put(id, {
          ...row,
          '${musicKey}Path': null,
          '${musicKey}Name': null,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${musicKey == 'affirmationMusic' ? 'Affirmation' : 'Encouragement'} music reset to default',
              ),
            ),
          );
        }
      }
      return;
    }
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'wav'],
      );
      if (!mounted || result.isEmpty) return;
      final file = result.single;
      final ext = file.extension?.toLowerCase();
      if (file.path == null || !['mp3', 'wav'].contains(ext)) {
        throw const FormatException();
      }
      final player = AudioPlayer();
      try {
        final loaded = player.setFilePath(file.path!);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => FutureBuilder<Duration?>(
            future: loaded,
            builder: (_, state) {
              final ready =
                  state.connectionState == ConnectionState.done &&
                  !state.hasError;
              return AlertDialog(
                title: const Text('Preview music'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(file.name, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    if (state.hasError)
                      const Text('Cannot open this audio file.')
                    else if (!ready)
                      const CircularProgressIndicator()
                    else
                      StreamBuilder<PlayerState>(
                        stream: player.playerStateStream,
                        builder: (_, snapshot) {
                          final ended =
                              snapshot.data?.processingState ==
                              ProcessingState.completed;
                          final playing = !ended && player.playing;
                          return IconButton.filled(
                            tooltip: playing ? 'Pause' : 'Play',
                            icon: Icon(
                              playing ? Icons.pause : Icons.play_arrow,
                            ),
                            onPressed: () async {
                              if (playing) return player.pause();
                              if (ended) await player.seek(Duration.zero);
                              if (dialog.mounted) await player.play();
                            },
                          );
                        },
                      ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: ready ? () => Navigator.pop(dialog, true) : null,
                    child: const Text('Confirm'),
                  ),
                ],
              );
            },
          ),
        );
        if (confirmed != true) return;
      } finally {
        await player.dispose();
      }
      final dir = await getApplicationSupportDirectory();
      final copy = await File(file.path!).copy(
        '${dir.path}/habit-$id-${DateTime.now().microsecondsSinceEpoch}.$ext',
      );
      final row = store.box.get(id);
      if (row == null) return;
      await store.box.put(id, {
        ...row,
        '${musicKey}Path': copy.path,
        '${musicKey}Name': file.name,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Music saved for ${row['name']}')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not add music. Try another MP3 or WAV file.'),
          ),
        );
      }
    }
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
                    return const Center(child: Text('Benefits'));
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
      if (reviewsToday(row) >= 2) {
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

    const green = Color(0xff00b96b);
    final today = DateUtils.dateOnly(DateTime.now());
    final current = DateUtils.addDaysToDate(today, 1 - today.weekday);
    final start = week ?? current;
    final days = List.generate(7, (i) => DateUtils.addDaysToDate(start, i));
    final dates = MaterialLocalizations.of(context);
    final ids = [...store.habitIds]
      ..sort((a, b) {
        final aReview = store.box.get(a)?['mode'] == reviewMode;
        final bReview = store.box.get(b)?['mode'] == reviewMode;
        if (aReview == bReview) return 0;
        return aReview ? -1 : 1;
      });
    final completed = ids
        .where(
          (id) => store.box.get(id)!['days'].contains(HabitStore.dayKey(today)),
        )
        .length;
    const accents = [
      Color(0xffd78951),
      Color(0xffe47b68),
      Color(0xff8f79c8),
      Color(0xff4c9b87),
      Color(0xff669bd1),
    ];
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
              if (store.draftIds.isNotEmpty)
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
                  label: Text('Drafts (${store.draftIds.length})'),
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
                  style: const TextStyle(color: Colors.black54),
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
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: ids.length,
                  itemBuilder: (context, index) {
                    final id = ids[index];
                    final row = store.box.get(id)!;
                    final name = row['name'] as String;
                    final checked = Set<String>.from(row['days']);
                    final done = checked.contains(HabitStore.dayKey(today));
                    final accent = row['color'] is int
                        ? Color(row['color'] as int)
                        : accents[index % accents.length];
                    final base = row['baseMode'] ?? row['mode'];
                    final icon =
                        HabitStyle.icons[row['icon']] ??
                        switch (base) {
                          'reading' => Icons.auto_stories_rounded,
                          'workout' => Icons.fitness_center_rounded,
                          'Dev' => Icons.code_rounded,
                          'med' => Icons.spa_rounded,
                          'morning' => Icons.wb_sunny_rounded,
                          'night' => Icons.nightlight_round,
                          _ => Icons.emoji_events_rounded,
                        };
                    var streak = 0;
                    var date = today;
                    if (!done) date = DateUtils.addDaysToDate(date, -1);
                    while (checked.contains(HabitStore.dayKey(date))) {
                      streak++;
                      date = DateUtils.addDaysToDate(date, -1);
                    }
                    return Container(
                      key: ValueKey(id),
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: accent.withValues(alpha: .35),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: .07),
                            blurRadius: 20,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: accent.withValues(alpha: .15),
                                ),
                                child: Icon(icon, color: accent, size: 26),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '🔥 Streak: $streak',
                                      style: const TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onLongPress: () =>
                                    resetHabitState(store, id, name),
                                child: Semantics(
                                  label: 'Done $name',
                                  onTap: () => gotoHabit(store, id, name),
                                  excludeSemantics: true,
                                  button: true,
                                  child: Tooltip(
                                    message: 'Open reward for $name',
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: done
                                            ? green
                                            : const Color(0xffeef5f1),
                                        foregroundColor: done
                                            ? Colors.white
                                            : const Color(0xff318562),
                                        minimumSize: const Size(48, 52),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                      ),
                                      onPressed: () =>
                                          gotoHabit(store, id, name),
                                      child: const Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.arrow_right_alt, size: 24),
                                          Text(
                                            'Goto',
                                            style: TextStyle(fontSize: 10),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 28,
                                child: PopupMenuButton<String>(
                                  padding: EdgeInsets.zero,
                                  onSelected: (action) {
                                    if (action == 'Edit') {
                                      edit(store, id);
                                    } else if (action ==
                                        'Additional settings') {
                                      additionalSettings(store, id);
                                    } else if (action == 'Delete') {
                                      remove(store, id, name);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    for (final action in [
                                      'Edit',
                                      if (row['challenge'] is Map)
                                        'Additional settings',
                                      if (row['mode'] == null ||
                                          row['custom'] == true)
                                        'Delete',
                                    ])
                                      PopupMenuItem(
                                        value: action,
                                        child: Text(action),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (row['kind'] != null) ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                row['mode'] == reviewMode
                                    ? '${reviewsToday(row)}/2 check-ins today · ${row['seconds']} sec'
                                    : habitSummary(row, checked, days),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                            if (row['kind'] == 'measurable' ||
                                row['repeat'] == 'multiple')
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: () =>
                                      logProgress(store, id, today),
                                  icon: const Icon(Icons.add_chart, size: 16),
                                  label: Text(
                                    'Log progress · ${row['amounts']?[HabitStore.dayKey(today)] ?? 0} ${row['unit']}',
                                  ),
                                ),
                              ),
                          ],
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              for (final day in days)
                                Expanded(
                                  child: Column(
                                    children: [
                                      Text(
                                        dates.narrowWeekdays[day.weekday % 7],
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.black45,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        decoration: BoxDecoration(
                                          color: accent.withValues(alpha: .07),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: day == today
                                                ? accent
                                                : Colors.transparent,
                                          ),
                                        ),
                                        child: Checkbox(
                                          semanticLabel:
                                              '$name ${HabitStore.dayKey(day)}',
                                          value: checked.contains(
                                            HabitStore.dayKey(day),
                                          ),
                                          activeColor: accent,
                                          side: BorderSide(
                                            color: accent.withValues(alpha: .3),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                          ),
                                          materialTapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          visualDensity: VisualDensity.compact,
                                          onChanged:
                                              row['mode'] == reviewMode ||
                                                  day.isAfter(today)
                                              ? null
                                              : (value) => save(
                                                  () => store.check(
                                                    id,
                                                    day,
                                                    value!,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${day.day}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: day == today
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: day.isAfter(today)
                                              ? Colors.black26
                                              : Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget draftCard(HabitStore store, int id) {
    final data = Map<String, dynamic>.from(
      store.box.get(id)!['draftData'] as Map,
    );
    final name = (data['name'] as String? ?? '').trim();
    final step = ((data['step'] as int?) ?? 0).clamp(0, 4);
    const steps = [
      'Habit type',
      'Name and style',
      'Tracking goal',
      'Reward animation',
      'Daily reminder',
    ];
    return Card(
      key: ValueKey('draft-$id'),
      elevation: 0,
      color: const Color(0xfff0f7f3),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xffcce5d7)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: const Icon(Icons.edit_note_rounded, color: Color(0xff318562)),
        title: Text(
          name.isEmpty ? 'Untitled habit' : name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('Draft · Step ${step + 1} of 5 · ${steps[step]}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openCreation(store, draftId: id),
      ),
    );
  }

  String habitSummary(Map row, Set<String> checked, List<DateTime> days) {
    final labels = <String>[
      row['direction'] == 'quit' ? 'Quit habit' : 'Build habit',
      if (row['challenge'] != null)
        '${checked.length.clamp(0, 90)}/90 days completed',
      if (row['repeat'] == 'weekly' && row['kind'] == 'measurable')
        '${days.fold<double>(0, (total, day) => total + ((row['amounts']?[HabitStore.dayKey(day)] as num?)?.toDouble() ?? 0))}/${row['target']} ${row['unit']} this week'
      else if (row['repeat'] == 'weekly')
        '${days.where((day) => checked.contains(HabitStore.dayKey(day))).length}/${(row['target'] as num).toInt()} days this week'
      else if (row['repeat'] == 'multiple')
        'Multiple per day'
      else
        'Daily',
      if (row['kind'] == 'measurable' && row['repeat'] != 'weekly')
        '${row['direction'] == 'quit' ? 'Limit' : 'Goal'}: ${row['target']} ${row['unit']}',
      ...List<String>.from(row['categories'] as List? ?? []),
      if (row['reminderMinutes'] is int)
        TimeOfDay(
          hour: (row['reminderMinutes'] as int) ~/ 60,
          minute: (row['reminderMinutes'] as int) % 60,
        ).format(context),
    ];
    return labels.join(' · ');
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
