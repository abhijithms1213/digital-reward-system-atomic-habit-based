import 'package:flutter/material.dart';
import '../../lottie/model/habit_models.dart';
import 'package:drewardsystem/core/constants/habit_style.dart';
import 'package:drewardsystem/core/notifications/habit_reminders.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import '../model/habit_flow.dart';

class HabitFormController extends ChangeNotifier {
  HabitFormController(
    this.store,
    this.editId,
    this.draftId,
    this.finish,
    this.onMove,
  ) {
    _restore();
  }
  final HabitStore store;
  final int? editId, draftId;
  final ValueChanged<String> finish;
  final VoidCallback onMove;
  bool _disposed = false;
  bool get remindersSupported => HabitReminders.instance.supported;
  void change(VoidCallback action) {
    action();
    notifyListeners();
  }

  bool challenge = false;
  String preset = '';
  String goal = '';
  num minutes = 5;
  bool advanced = false;
  num cravingMinutes = 1;
  num encouragementMinutes = 1;
  final affirmations = List.filled(5, '');
  final encouragements = List.filled(5, '');
  bool get guided => direction == 'build' && challenge;

  List<int> get flow =>
      habitSteps(editing: editId != null, guided: guided, direction: direction);
  int get position => flow.indexOf(step);
  Map<String, dynamic> get plan => {
    'preset': preset,
    'goal': goal,
    'minutes': minutes,
    'advanced': advanced,
    'cravingMinutes': cravingMinutes,
    'encouragementMinutes': encouragementMinutes,
    'affirmations': affirmations.toList(),
    'encouragements': encouragements.toList(),
  };
  final name = TextEditingController();
  final target = TextEditingController(text: '2');
  final stacking = TextEditingController();
  final affirmationInput = TextEditingController();
  final encouragementInput = TextEditingController();
  int step = 5;
  String direction = 'build';
  String icon = 'book';
  Color color = HabitStyle.colors[3];
  String repeat = 'daily';
  final categories = <String>{};
  String reward = Categories.defaults.first.modeName;
  bool reminder = false;
  int reminderMinutes = 9 * 60;
  bool saving = false;
  String? error;

  bool get messageStepReady =>
      step != 7 && step != 9 ||
      (step == 7 ? affirmations : encouragements)
              .where((text) => text.trim().isNotEmpty)
              .length >=
          2;

  @override
  void dispose() {
    name.dispose();
    target.dispose();
    stacking.dispose();
    affirmationInput.dispose();
    encouragementInput.dispose();
    _disposed = true;
    super.dispose();
  }

  void _restore() {
    final row = editId != null
        ? store.box.get(editId)
        : draftId == null
        ? null
        : store.box.get(draftId);
    if (row == null || (editId == null && row['draft'] != true)) return;
    final data = editId != null
        ? <String, dynamic>{
            'step': 0,
            'name': row['name'],
            'direction': row['direction'] ?? 'build',
            'challenge': row['challenge'] is Map,
            'plan': row['challenge'],
            'reward': row['baseMode'],
            'stacking': row['habitStacking'],
            'icon': row['icon'],
            'color': row['color'],
            'repeat': row['repeat'],
            'target': '${row['target'] ?? 2}',
            'categories': row['categories'],
            'reminder': row['reminderMinutes'] != null,
            'reminderMinutes': row['reminderMinutes'],
          }
        : Map<String, dynamic>.from(row['draftData'] as Map);
    step = editId != null
        ? 1
        : ((data['step'] as int?) ?? 0).clamp(0, titles.length - 1);
    name.text = data['name'] as String? ?? '';
    goal = row['goal'] as String? ?? '';
    target.text = data['target'] as String? ?? '2';
    stacking.text = data['stacking'] as String? ?? '';
    direction = data['direction'] as String? ?? 'build';
    challenge = data['challenge'] == true;
    if (data['plan'] case final Map saved) {
      preset = saved['preset'];
      goal = saved['goal'];
      num restore(String key, List<num> choices, num fallback) {
        final value = num.tryParse('${saved[key]}');
        return choices.contains(value) ? value! : fallback;
      }

      minutes = restore('minutes', taskTimes, 5);
      advanced = saved['advanced'] == true;
      cravingMinutes = restore('cravingMinutes', phraseTimes, 1);
      encouragementMinutes = restore('encouragementMinutes', phraseTimes, 1);
      affirmations.setAll(0, List<String>.from(saved['affirmations']));
      encouragements.setAll(0, List<String>.from(saved['encouragements']));
    }
    icon = data['icon'] as String? ?? 'book';
    color = Color(data['color'] as int? ?? HabitStyle.colors[3].toARGB32());
    repeat = data['repeat'] as String? ?? 'daily';
    categories.addAll(List<String>.from(data['categories'] as List? ?? []));
    final savedReward = data['reward'] as String?;
    if (Categories.defaults.any((item) => item.modeName == savedReward)) {
      reward = savedReward!;
    }
    reminder = data['reminder'] == true;
    reminderMinutes = data['reminderMinutes'] as int? ?? 9 * 60;
  }

  Future<void> saveDraft() async {
    if (saving) return;

    change(() {
      saving = true;
      error = null;
    });
    try {
      await store.saveDraft({
        'step': step,
        'stepLabel': titles[step],
        'position': position,
        'total': flow.length,
        'challenge': challenge,
        'plan': plan,
        'name': name.text,
        'target': target.text,
        'direction': direction,
        'icon': icon,
        'color': color.toARGB32(),
        'repeat': repeat,
        'categories': categories.toList(),
        'reward': reward,
        'stacking': stacking.text.trim(),
        'reminder': reminder,
        'reminderMinutes': reminderMinutes,
      }, id: draftId);
      if (!_disposed) finish('draft');
    } catch (_) {
      if (!_disposed) {
        change(() => error = 'Could not save your draft. Please try again.');
      }
    } finally {
      if (!_disposed) change(() => saving = false);
    }
  }

  void move(int value) {
    change(() {
      step = value;
      error = null;
    });
    onMove();
  }

  String? validateName() {
    final text = name.text.trim();
    if (text.isEmpty) return 'Enter a habit name to continue.';
    if (store.habitIds.any(
      (id) =>
          id != editId &&
          store.box.get(id)!['name'].toString().trim().toLowerCase() ==
              text.toLowerCase(),
    )) {
      return 'A habit with this name already exists.';
    }
    return null;
  }

  Future<void> next() async {
    if (saving) return;
    String? message;
    if ((step == 7 || step == 9) && !messageStepReady) {
      message = 'Add at least two entries to continue.';
    }
    if (step == 1) message = validateName();
    if (step == 2 && repeat != 'daily') {
      final number = int.tryParse(target.text);
      if (number == null || number <= 0 || (repeat == 'weekly' && number > 7)) {
        message = repeat == 'weekly'
            ? 'Choose a weekly goal between 1 and 7 days.'
            : 'Enter a positive whole number.';
      }
    }
    if (message != null) {
      change(() => error = message);
      return;
    }
    if (position < flow.length - 1) {
      move(flow[position + 1]);
      return;
    }
    change(() {
      saving = true;
      error = null;
    });
    try {
      final duplicate = validateName();
      if (duplicate != null) {
        change(() {
          step = 1;
          error = duplicate;
        });
        return;
      }
      await store.addCustom(
        name.text.trim(),
        reward,
        draftId: draftId,
        existingId: editId,
        settings: {
          'kind': 'tick',
          'goal': goal.trim(),
          if (guided)
            'challenge': {
              ...plan,
              'goal': goal.trim(),
              'affirmations': affirmations
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList(),
              'encouragements': encouragements
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList(),
              'cravingMinutes': advanced ? cravingMinutes : 1,
              'encouragementMinutes': advanced ? encouragementMinutes : 1,
            },
          'direction': direction,
          'icon': icon,
          'color': color.toARGB32(),
          'repeat': repeat,
          'target': repeat == 'daily' ? 1.0 : double.parse(target.text),
          'unit': 'times',
          'categories': categories.toList(),
          'reminderMinutes': reminder ? reminderMinutes : null,
          'habitStacking': stacking.text.trim(),
        },
      );
      if (!_disposed) {
        finish(guided && editId == null ? 'challenge' : 'completed');
      }
    } catch (_) {
      if (!_disposed) {
        change(
          () => error =
              'Could not save your habit or reminder. Please try again.',
        );
      }
    } finally {
      if (!_disposed) change(() => saving = false);
    }
  }

  Future<void> enableReminder(bool value) async {
    if (!value) {
      change(() => reminder = false);
      return;
    }
    try {
      final allowed = await HabitReminders.instance.requestPermission();
      if (_disposed) return;
      change(() {
        reminder = allowed;
        error = allowed
            ? null
            : 'Allow notifications in your device settings to enable reminders.';
      });
    } catch (_) {
      if (!_disposed) {
        change(
          () => error = 'Could not enable notifications. Please try again.',
        );
      }
    }
  }

  void addMessage(List<String> values, TextEditingController input) {
    final text = input.text.trim();
    if (text.isEmpty) return;
    final index = values.indexWhere((value) => value.trim().isEmpty);
    if (index < 0) return;
    change(() {
      values[index] = text;
      input.clear();
    });
  }
}
