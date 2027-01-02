import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:io';
import 'package:drewardsystem/screens/tracker/store.dart';
import 'package:drewardsystem/screens/tracker/zen_mode.dart';
import '../viewmodel/habit_settings_controller.dart';

Future<void> _zenSettings(
  BuildContext context,
  HabitSettingsController controller,
) async {
  final row = controller.row;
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
  if (!context.mounted) return;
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
                    return (app['label'] ?? '').toLowerCase().contains(query) ||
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
                                      const fallback = Icon(Icons.apps_rounded);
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
                      await controller.saveZen(selected);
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
}

Future<void> showHabitSettings(
  BuildContext context,
  HabitStore store,
  int id,
) async {
  final controller = HabitSettingsController(store, id);
  final row = controller.row;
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
              onPressed: () => Navigator.pop(sheet, 'resetEncouragementMusic'),
              child: const Text('Reset'),
            ),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted || choice == null) return;
  if (choice == 'zen') {
    await _zenSettings(context, controller);
    return;
  }
  if (choice == 'image' || choice == 'clearImage') {
    try {
      final reset = choice == 'clearImage';
      final picked = reset ? null : await controller.pickImage();
      if (!context.mounted || (!reset && picked == null)) return;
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
      await controller.saveImage(picked, useForAffirmations);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              reset ? 'Task background reset' : 'Task background saved',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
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
    final label = switch (musicKey) {
      'taskMusic' => 'Task',
      'affirmationMusic' => 'Affirmation',
      _ => 'Encouragement',
    };
    if (row != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Reset music?'),
          content: Text('Reset ${label.toLowerCase()} music to the default?'),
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
      await controller.resetMusic(musicKey);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label music reset to default')),
        );
      }
    }
    return;
  }
  try {
    final file = await controller.pickMusic();
    if (!context.mounted || file == null) return;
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
                          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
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
    final name = await controller.saveMusic(musicKey, file);
    if (name == null) return;
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Music saved for $name')));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not add music. Try another MP3 or WAV file.'),
        ),
      );
    }
  }
}
