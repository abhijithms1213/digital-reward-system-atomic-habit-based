import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

import '../../screens/lottie/model/habit_models.dart';
import '../notifications/habit_reminders.dart';

class HabitStore {
  HabitStore(this.box);
  static int streak(Set<String> days, DateTime today) {
    var date = DateTime(today.year, today.month, today.day);
    DateTime previous() => DateTime(date.year, date.month, date.day - 1);
    if (!days.contains(dayKey(date))) date = previous();
    var count = 0;
    while (days.contains(dayKey(date))) {
      count++;
      date = previous();
    }
    return count;
  }

  final Box<Map> box;

  List<int> get habitIds => box.keys
      .cast<int>()
      .where((id) => box.get(id)?['draft'] != true)
      .toList();

  List<int> get draftIds => box.keys
      .cast<int>()
      .where((id) => box.get(id)?['draft'] == true)
      .toList()
      .reversed
      .toList();

  Future<int> saveDraft(Map<String, dynamic> data, {int? id}) async {
    final row = <String, dynamic>{
      'draft': true,
      'name': data['name'] ?? '',
      'draftData': data,
    };
    if (id == null) return box.add(row);
    if (box.get(id)?['draft'] != true) {
      throw StateError('This draft is no longer available.');
    }
    await box.put(id, row);
    return id;
  }

  static const boxName = 'habits_v1';
  static Future<HabitStore>? _opening;

  static Future<HabitStore> open() => _opening ??= _load().whenComplete(() {
    _opening = null;
  });

  static Future<HabitStore> _load() async {
    final path = kIsWeb || Hive.isBoxOpen(boxName)
        ? null
        : (await getApplicationSupportDirectory()).path;
    final store = HabitStore(await Hive.openBox<Map>(boxName, path: path));
    // Built-in categories are reward animations, not habits. Older versions
    // seeded one habit for every category; remove those legacy rows so users
    // start with an empty tracker and add only the habits they want.
    final builtInModes = Categories.defaults
        .map((item) => item.modeName)
        .toSet();
    for (final id in store.habitIds.toList()) {
      final row = store.box.get(id);
      if (row?['custom'] != true && builtInModes.contains(row?['mode'])) {
        await store.box.delete(id);
      }
    }
    return store;
  }

  Future<void> completeMode(String mode, DateTime day) {
    final id = habitIds.firstWhere((key) => box.get(key)!['mode'] == mode);
    return check(id, day, true);
  }

  Future<int> add(String name) => box.add({'name': name, 'days': <String>[]});

  Future<Categories> addCustom(
    String name,
    String baseMode, {
    Map<String, dynamic> settings = const {},
    int? draftId,
    int? existingId,
  }) async {
    final base = Categories.defaults.firstWhere(
      (category) => category.modeName == baseMode,
    );
    final targetId = existingId ?? draftId;
    final draft = targetId == null ? null : box.get(targetId);
    final editing = existingId != null && draft?['custom'] == true;
    if (targetId != null && draft?['draft'] != true && !editing) {
      throw StateError('This draft is no longer available.');
    }
    final mode = 'custom:${DateTime.now().microsecondsSinceEpoch}';
    final row = <String, dynamic>{
      ...settings,
      'mode': mode,
      'name': name,
      'baseMode': baseMode,
      'lottieResource': base.lottieResource,
      'custom': true,
      'days': editing
          ? List<String>.from(draft?['days'] as List? ?? const [])
          : <String>[],
    };
    final id = targetId ?? await box.add(row);
    if (targetId != null) await box.put(id, row);
    final reminder = settings['reminderMinutes'] as int?;
    if (reminder != null) {
      try {
        await HabitReminders.instance.schedule(id, name, reminder);
      } catch (_) {
        if (draft == null) {
          await box.delete(id);
        } else {
          await box.put(id, draft);
        }
        await HabitReminders.instance.cancel(id);
        rethrow;
      }
    }
    return Categories.custom(
      modeName: mode,
      name: name,
      lottieResource: base.lottieResource,
    );
  }

  List<Categories> customCategories() {
    return [
      for (final id in habitIds)
        if (box.get(id)?['custom'] == true)
          Categories.custom(
            modeName: box.get(id)!['mode'] as String,
            name: box.get(id)!['name'] as String,
            lottieResource: box.get(id)!['lottieResource'] as String,
          ),
    ];
  }

  static String dayKey(DateTime day) => DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).toIso8601String().split('T').first;

  Future<void> check(int id, DateTime day, bool done) {
    final row = box.get(id)!;
    final days = Set<String>.from(row['days']);
    if (done) {
      days.add(dayKey(day));
    } else {
      days.remove(dayKey(day));
    }
    final amounts = Map<String, dynamic>.from(row['amounts'] as Map? ?? {});
    if (done) {
      amounts[dayKey(
        day,
      )] = row['direction'] == 'quit' && row['kind'] == 'measurable'
          ? 0.0
          : (row['target'] as num? ?? 1).toDouble();
    } else {
      amounts.remove(dayKey(day));
    }
    return box.put(id, {...row, 'days': days.toList(), 'amounts': amounts});
  }

  Future<void> logAmount(int id, DateTime day, double amount) async {
    if (!amount.isFinite || amount < 0) throw ArgumentError.value(amount);
    final row = box.get(id)!;
    final amounts = Map<String, dynamic>.from(row['amounts'] as Map? ?? {});
    amounts[dayKey(day)] = amount;
    final target = (row['target'] as num? ?? 1).toDouble();
    final success = row['repeat'] == 'weekly' && row['kind'] == 'measurable'
        ? (row['direction'] == 'quit' ? amount <= target : amount > 0)
        : row['direction'] == 'quit'
        ? amount <= target
        : amount >= target;
    final days = Set<String>.from(row['days']);
    if (success) {
      days.add(dayKey(day));
    } else {
      days.remove(dayKey(day));
    }
    await box.put(id, {...row, 'amounts': amounts, 'days': days.toList()});
  }

  Future<void> delete(int id) async {
    if (box.get(id)?['reminderMinutes'] != null) {
      await HabitReminders.instance.cancel(id);
    }
    await box.delete(id);
  }

  List<String> daysForMode(String mode) {
    for (final id in habitIds) {
      final row = box.get(id);
      if (row?['mode'] == mode) {
        return List<String>.from(row?['days'] as List? ?? const []);
      }
    }
    return const [];
  }

  bool isDoneToday(String mode, [DateTime? now]) {
    return daysForMode(mode).contains(dayKey(now ?? DateTime.now()));
  }

  int streakForMode(String mode, [DateTime? now]) {
    final days = daysForMode(mode).toSet();
    final current = now ?? DateTime.now();
    var date = DateTime(current.year, current.month, current.day);
    var count = 0;
    while (days.contains(dayKey(date))) {
      count++;
      date = date.subtract(const Duration(days: 1));
    }
    return count;
  }
}
