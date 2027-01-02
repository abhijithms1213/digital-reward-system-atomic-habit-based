import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/storage/habit_store.dart';
import '../../review/model/review_data.dart';

typedef Memory = ({String label, String text, String? voice});

class MemoryController {
  MemoryController(this.store);
  final HabitStore store;
  late final Box<Map> _notes;

  Future<void> load() async {
    const name = 'habit_memories_v1';
    final path = kIsWeb || Hive.isBoxOpen(name)
        ? null
        : (await getApplicationSupportDirectory()).path;
    _notes = await Hive.openBox<Map>(name, path: path);
  }

  Map<int, String> get habits => {
    for (final id in store.habitIds)
      if (store.box.get(id)?['mode'] != reviewMode)
        id: store.box.get(id)!['name'] as String,
  };

  Iterable<Memory> memories(int? habitId) => _notes.values
      .where((note) => note['habitId'] == habitId)
      .map(
        (note) => (
          label: (note['label'] ?? note['text']) as String,
          text: note['text'] as String,
          voice: note['voice'] as String?,
        ),
      );

  Future<void> add(Memory note, int? habitId) async {
    await _notes.add({
      'label': note.label,
      'text': note.text,
      'voice': note.voice,
      'habitId': habitId,
    });
  }
}
