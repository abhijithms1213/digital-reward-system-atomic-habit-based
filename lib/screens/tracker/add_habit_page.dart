import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../lottie/model/habit_models.dart';
import 'habit_style.dart';
import 'reminders.dart';
import 'store.dart';

class AddHabitPage extends StatefulWidget {
  const AddHabitPage({
    super.key,
    required this.store,
    this.draftId,
    this.editId,
  });
  final HabitStore store;
  final int? draftId;
  final int? editId;

  @override
  State<AddHabitPage> createState() => _AddHabitPageState();
}

class _AddHabitPageState extends State<AddHabitPage> {
  static const green = Color(0xff00b96b);
  static const titles = [
    'What kind of habit?',
    'Name your habit',
    'How do you track it?',
    'Choose your reward',
    'Set a daily reminder',
    'Choose your plan',
    'Choose your habit',
    'What feels good about it?',
    'Set your daily timer',
    'Words of encouragement',
    'Habit stacking',
  ];
  bool challenge = false;
  String preset = '';
  String goal = '';
  static const taskTimes = <num>[0.5, 1, 2, 5, 10];
  static const phraseTimes = <num>[0.5, 1];
  num minutes = 5;
  bool advanced = false;
  num cravingMinutes = 1;
  num encouragementMinutes = 1;
  final affirmations = List.filled(5, '');
  final encouragements = List.filled(5, '');
  bool get guided => direction == 'build' && challenge;
  List<int> get flow => widget.editId != null
      ? [
          1,
          if (guided) ...[7, 8, 9],
          3,
          10,
          4,
        ]
      : [
          if (direction == 'build') 5,
          if (guided) ...[1, 7, 8, 9],
          if (!guided) 1,
          2,
          3,
          10,
          4,
        ];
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
  final scroll = ScrollController();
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
    scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final row = widget.editId != null
        ? widget.store.box.get(widget.editId)
        : widget.draftId == null
        ? null
        : widget.store.box.get(widget.draftId);
    if (row == null || (widget.editId == null && row['draft'] != true)) return;
    final data = widget.editId != null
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
    step = widget.editId != null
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
    FocusScope.of(context).unfocus();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.store.saveDraft({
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
      }, id: widget.draftId);
      if (mounted) Navigator.pop(context, 'draft');
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save your draft. Please try again.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void move(int value) {
    FocusScope.of(context).unfocus();
    setState(() {
      step = value;
      error = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  String? validateName() {
    final text = name.text.trim();
    if (text.isEmpty) return 'Enter a habit name to continue.';
    if (widget.store.habitIds.any(
      (id) =>
          id != widget.editId &&
          widget.store.box.get(id)!['name'].toString().trim().toLowerCase() ==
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
      setState(() => error = message);
      return;
    }
    if (position < flow.length - 1) {
      move(flow[position + 1]);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final duplicate = validateName();
      if (duplicate != null) {
        setState(() {
          step = 1;
          error = duplicate;
        });
        return;
      }
      await widget.store.addCustom(
        name.text.trim(),
        reward,
        draftId: widget.draftId,
        existingId: widget.editId,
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
      if (mounted) {
        Navigator.pop(
          context,
          guided && widget.editId == null ? 'challenge' : 'completed',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not save your habit or reminder. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> enableReminder(bool value) async {
    if (!value) {
      setState(() => reminder = false);
      return;
    }
    try {
      final allowed = await HabitReminders.instance.requestPermission();
      if (!mounted) return;
      setState(() {
        reminder = allowed;
        error = allowed
            ? null
            : 'Allow notifications in your device settings to enable reminders.';
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not enable notifications. Please try again.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: position <= 0 && !saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !saving && position > 0) move(flow[position - 1]);
      },
      child: Scaffold(
        backgroundColor: const Color(0xfffbfcfb),
        appBar: AppBar(
          backgroundColor: const Color(0xfffbfcfb),
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: saving
                ? null
                : () {
                    if (position > 0) {
                      move(flow[position - 1]);
                    } else {
                      Navigator.pop(context);
                    }
                  },
          ),
          title: const Text('New habit', style: TextStyle(fontSize: 16)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Center(
                child: Text(
                  '${position + 1} / ${flow.length}',
                  style: const TextStyle(color: Colors.black45),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                child: Row(
                  children: List.generate(
                    flow.length,
                    (index) => Expanded(
                      child: Container(
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: index <= position
                              ? green
                              : const Color(0xffe5ebe7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        titles[step],
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 28),
                      ...switch (step) {
                        0 => typeStep(),
                        5 => [
                          option(
                            '90-day challenge',
                            'Recommended · Daily affirmations and a timed practice',
                            Icons.flag_outlined,
                            challenge,
                            widget.editId == null
                                ? () => setState(() => challenge = true)
                                : () {},
                          ),
                          option(
                            'Normal',
                            'Track your habit at your own pace',
                            Icons.check_circle_outline,
                            !challenge,
                            widget.editId == null
                                ? () => setState(() => challenge = false)
                                : () {},
                          ),
                        ],
                        7 => messages(affirmations, true),
                        8 => [
                          section('Task time'),
                          timeTiles(taskTimes, minutes, (v) => minutes = v),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Advanced timing'),
                            value: advanced,
                            onChanged: (value) =>
                                setState(() => advanced = value),
                          ),
                          if (advanced) ...[
                            section('Affirmations'),
                            timeTiles(
                              phraseTimes,
                              cravingMinutes,
                              (v) => cravingMinutes = v,
                            ),
                            section('Encouragement'),
                            timeTiles(
                              phraseTimes,
                              encouragementMinutes,
                              (v) => encouragementMinutes = v,
                            ),
                          ],
                        ],
                        9 => messages(encouragements, false),
                        1 => nameStep(),
                        2 => trackingStep(),
                        3 => rewardStep(),
                        10 => stackingStep(),
                        _ => reminderStep(),
                      },
                    ],
                  ),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 8,
                  ),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: OutlinedButton(
                          onPressed: saving ? null : saveDraft,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: green,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const Text('Save draft'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: FilledButton(
                          onPressed: saving ? null : next,
                          style: FilledButton.styleFrom(
                            backgroundColor: green,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Text(
                            saving
                                ? 'Saving…'
                                : step == 4
                                ? 'Save habit'
                                : 'Continue',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget option(
    String title,
    String subtitle,
    IconData symbol,
    bool selected,
    VoidCallback onTap, {
    Color accent = green,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: selected ? accent.withValues(alpha: .08) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: selected ? accent : const Color(0xffdfe7e2),
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(symbol, color: accent, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: selected ? accent : Colors.black26,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> messages(List<String> values, bool before) {
    final input = before ? affirmationInput : encouragementInput;
    final label = before ? 'affirmation' : 'encouragement';
    final entries = values.where((value) => value.trim().isNotEmpty).toList();
    return [
      info(
        before
            ? 'Write up to five positive things you look forward to. For example, “I feel calmer after I meditate.”'
            : 'Write up to five encouraging words or short phrases for yourself.',
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: input,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: 'Add $label',
                hintText: 'Type a sentence',
                counterText: '',
              ),
              onSubmitted: (_) => addMessage(values, input),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Add',
            onPressed: entries.length >= 5
                ? null
                : () => addMessage(values, input),
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      const SizedBox(height: 12),
      for (final entry in entries)
        Card(
          color: green.withValues(alpha: .12),
          child: ListTile(
            dense: true,
            leading: Icon(Icons.check_circle, color: green),
            title: Text(entry),
            trailing: IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                final index = values.indexOf(entry);
                if (index >= 0) values[index] = '';
              }),
            ),
          ),
        ),
      if (entries.length == 5)
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text('Maximum of 5 entries reached.'),
        ),
    ];
  }

  void addMessage(List<String> values, TextEditingController input) {
    final text = input.text.trim();
    if (text.isEmpty) return;
    final index = values.indexWhere((value) => value.trim().isEmpty);
    if (index < 0) return;
    setState(() {
      values[index] = text;
      input.clear();
    });
  }

  List<Widget> typeStep() => [
    option(
      'Build a habit',
      'Create a positive routine',
      Icons.trending_up_rounded,
      direction == 'build',
      () => setState(() => direction = 'build'),
    ),
    option(
      'Quit a habit',
      'Leave an unwanted habit behind',
      Icons.block_rounded,
      direction == 'quit',
      () => setState(() => direction = 'quit'),
    ),
    const SizedBox(height: 20),
    info(
      direction == 'build'
          ? 'Tick off each day you complete your habit to build your streak.'
          : 'Tick off each day you avoid the habit to build your streak.',
    ),
  ];

  Widget timeTiles(List<num> choices, num selected, ValueChanged<num> select) =>
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final value in choices)
            ChoiceChip(
              label: Text(value == 0.5 ? '30 sec' : '$value min'),
              selected: value == selected,
              selectedColor: green.withValues(alpha: .13),
              side: BorderSide(
                color: value == selected ? green : Colors.black12,
              ),
              onSelected: (_) => setState(() => select(value)),
            ),
        ],
      );

  Widget section(String title) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
  );
  Widget info(String text) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: green.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      text,
      style: const TextStyle(color: Color(0xff42735c), height: 1.5),
    ),
  );

  List<Widget> nameStep() => [
    Center(
      child: Container(
        width: 94,
        height: 94,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .15),
          shape: BoxShape.circle,
        ),
        child: Icon(HabitStyle.icons[icon], size: 44, color: color),
      ),
    ),
    const SizedBox(height: 24),
    TextField(
      controller: name,
      maxLength: 60,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        labelText: 'Habit name',
        hintText: 'e.g., Morning run, Read books',
      ),
    ),
    section('Goal · Recommended'),
    TextFormField(
      key: const ValueKey('goal'),
      initialValue: goal,
      onChanged: (v) => goal = v,
      maxLength: 160,
      decoration: const InputDecoration(labelText: 'Your goal (optional)'),
    ),
    section('Select icon'),
    Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final entry in HabitStyle.icons.entries)
          Semantics(
            selected: icon == entry.key,
            child: IconButton(
              tooltip: entry.key,
              onPressed: () => setState(() => icon = entry.key),
              style: IconButton.styleFrom(
                backgroundColor: icon == entry.key
                    ? color.withValues(alpha: .14)
                    : Colors.white,
                side: BorderSide(
                  color: icon == entry.key ? color : const Color(0xffe5e9e7),
                ),
                padding: const EdgeInsets.all(14),
              ),
              icon: Icon(
                entry.value,
                color: icon == entry.key ? color : Colors.black45,
              ),
            ),
          ),
      ],
    ),
    section('Select color'),
    Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (var i = 0; i < HabitStyle.colors.length; i++)
          Semantics(
            label: 'Color ${i + 1}',
            selected: color == HabitStyle.colors[i],
            button: true,
            child: InkWell(
              onTap: () => setState(() => color = HabitStyle.colors[i]),
              customBorder: const CircleBorder(),
              child: CircleAvatar(
                radius: 23,
                backgroundColor: HabitStyle.colors[i],
                child: color == HabitStyle.colors[i]
                    ? const Icon(Icons.check, color: Colors.white)
                    : null,
              ),
            ),
          ),
      ],
    ),
  ];

  List<Widget> trackingStep() => [
    section('Repeat goal'),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in {
          'daily': 'Once a day',
          'multiple': 'Multiple per day',
          'weekly': 'Weekly goal',
        }.entries)
          ChoiceChip(
            label: Text(entry.value),
            selected: repeat == entry.key,
            onSelected: (_) => setState(() => repeat = entry.key),
          ),
      ],
    ),
    if (repeat != 'daily') ...[
      const SizedBox(height: 20),
      TextField(
        controller: target,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: repeat == 'weekly'
              ? 'Days per week (1–7)'
              : 'Times per day',
        ),
      ),
    ],
    section('Categories'),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in [
          'Art',
          'Finances',
          'Fitness',
          'Health',
          'Nutrition',
          'Social',
          'Study',
          'Work',
          'Morning',
          'Day',
          'Evening',
          'Other',
          ...categories.where(
            (item) => ![
              'Art',
              'Finances',
              'Fitness',
              'Health',
              'Nutrition',
              'Social',
              'Study',
              'Work',
              'Morning',
              'Day',
              'Evening',
              'Other',
            ].contains(item),
          ),
        ])
          FilterChip(
            label: Text(item),
            selected: categories.contains(item),
            onSelected: (selected) => setState(
              () => selected ? categories.add(item) : categories.remove(item),
            ),
          ),
        ActionChip(label: const Text('+ Custom'), onPressed: customCategory),
      ],
    ),
    const SizedBox(height: 20),
    info(
      repeat == 'weekly'
          ? 'Your weekly goal runs Monday to Sunday.'
          : direction == 'quit'
          ? 'Tick off each day you avoid the habit.'
          : 'Check in each day to build your routine.',
    ),
  ];

  Future<void> customCategory() async {
    var input = '';
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Custom category'),
        content: TextField(
          onChanged: (value) => input = value,
          autofocus: true,
          maxLength: 24,
          decoration: const InputDecoration(labelText: 'Category name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, input.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (mounted && value != null && value.isNotEmpty) {
      setState(() => categories.add(value));
    }
  }

  List<Widget> rewardStep() => [
    const Text(
      'Tap to select. Hold an animation to preview it; release to stop.',
      style: TextStyle(color: Colors.black54, height: 1.5),
    ),
    const SizedBox(height: 20),
    GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: .88,
      children: [
        for (final item in Categories.defaults)
          RewardChoice(
            category: item,
            selected: reward == item.modeName,
            onSelected: () => setState(() => reward = item.modeName),
          ),
      ],
    ),
  ];

  List<Widget> stackingStep() => [
    const Text(
      'Attach this habit to something you already do every day.',
      style: TextStyle(color: Colors.black54, height: 1.5),
    ),
    const SizedBox(height: 16),
    TextField(
      controller: stacking,
      maxLength: 120,
      decoration: const InputDecoration(
        labelText: 'Habit stacking (Recommended)',
        hintText: 'After morning tea, I will do this habit',
        border: UnderlineInputBorder(),
      ),
    ),
  ];

  List<Widget> reminderStep() => [
    const Text(
      'Choose a gentle nudge for your daily routine.',
      style: TextStyle(color: Colors.black54),
    ),
    const SizedBox(height: 16),
    SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: const Text('Daily reminder'),
      value: reminder,
      onChanged: HabitReminders.instance.supported ? enableReminder : null,
    ),
    if (!HabitReminders.instance.supported)
      info('Daily notifications are available on Android and iOS.'),
    if (reminder) ...[
      const SizedBox(height: 24),
      Text(
        TimeOfDay(
          hour: reminderMinutes ~/ 60,
          minute: reminderMinutes % 60,
        ).format(context),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
      ),
      SizedBox(
        height: 190,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.time,
          initialDateTime: DateTime(
            2026,
            1,
            1,
            reminderMinutes ~/ 60,
            reminderMinutes % 60,
          ),
          onDateTimeChanged: (date) =>
              setState(() => reminderMinutes = date.hour * 60 + date.minute),
        ),
      ),
    ],
    const SizedBox(height: 24),
    info(
      'Ready to start ${name.text.trim()}? Your habit and chosen reward will appear on the home page.',
    ),
  ];
}

class RewardChoice extends StatefulWidget {
  const RewardChoice({
    super.key,
    required this.category,
    required this.selected,
    required this.onSelected,
  });
  final Categories category;
  final bool selected;
  final VoidCallback onSelected;
  @override
  State<RewardChoice> createState() => _RewardChoiceState();
}

class _RewardChoiceState extends State<RewardChoice>
    with SingleTickerProviderStateMixin {
  late final animation = AnimationController(vsync: this);
  bool holding = false;
  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  void stop() {
    if (!holding) return;
    setState(() => holding = false);
    animation.stop();
    animation.value = 0;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Reward ${widget.category.modeName}',
    selected: widget.selected,
    button: true,
    child: Listener(
      onPointerUp: (_) => stop(),
      onPointerCancel: (_) => stop(),
      child: GestureDetector(
        onTap: widget.onSelected,
        onLongPressStart: (_) {
          setState(() => holding = true);
          if (animation.duration != null) animation.repeat();
        },
        onLongPressEnd: (_) => stop(),
        onLongPressCancel: stop,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.selected ? const Color(0xffecf9f1) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.selected
                  ? const Color(0xff00b96b)
                  : const Color(0xffdfe7e2),
              width: widget.selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Lottie.asset(
                  widget.category.lottieResource,
                  controller: animation,
                  onLoaded: (composition) {
                    animation.duration = composition.duration;
                    if (holding) animation.repeat();
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                holding ? 'Previewing…' : widget.category.label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Icon(
                widget.selected
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                size: 18,
                color: widget.selected
                    ? const Color(0xff00b96b)
                    : Colors.black26,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
