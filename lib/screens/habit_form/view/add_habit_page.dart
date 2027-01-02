import '../viewmodel/habit_form_controller.dart';
import '../model/habit_flow.dart';
import 'widgets/reward_choice.dart';
export 'widgets/reward_choice.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../lottie/model/habit_models.dart';
import 'package:drewardsystem/core/constants/habit_style.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';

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

  final scroll = ScrollController();
  late final HabitFormController form;
  @override
  void initState() {
    super.initState();
    form = HabitFormController(
      widget.store,
      widget.editId,
      widget.draftId,
      (result) => Navigator.pop(context, result),
      () {
        FocusScope.of(context).unfocus();
        if (scroll.hasClients) scroll.jumpTo(0);
      },
    )..addListener(refresh);
  }

  void refresh() => setState(() {});
  void saveDraft() {
    FocusScope.of(context).unfocus();
    form.saveDraft();
  }

  @override
  void dispose() {
    form.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !form.saving && (widget.draftId != null || form.position <= 0),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop &&
            widget.draftId == null &&
            !form.saving &&
            form.position > 0) {
          form.move(form.flow[form.position - 1]);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xfffbfcfb),
        appBar: AppBar(
          backgroundColor: const Color(0xfffbfcfb),
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: form.saving
                ? null
                : () {
                    if (form.position > 0) {
                      form.move(form.flow[form.position - 1]);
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
                  '${form.position + 1} / ${form.flow.length}',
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
                    form.flow.length,
                    (index) => Expanded(
                      child: Container(
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: index <= form.position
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
                        titles[form.step],
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 28),
                      ...switch (form.step) {
                        0 => typeStep(),
                        5 => [
                          option(
                            '90-day challenge',
                            'Recommended · Daily affirmations and a timed practice',
                            Icons.flag_outlined,
                            form.challenge,
                            widget.editId == null
                                ? () => form.change(() => form.challenge = true)
                                : () {},
                          ),
                          option(
                            'Normal',
                            'Track your habit at your own pace',
                            Icons.check_circle_outline,
                            !form.challenge,
                            widget.editId == null
                                ? () =>
                                      form.change(() => form.challenge = false)
                                : () {},
                          ),
                        ],
                        7 => messages(form.affirmations, true),
                        8 => [
                          section('Task time'),
                          timeTiles(
                            taskTimes,
                            form.minutes,
                            (v) => form.minutes = v,
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Advanced timing'),
                            value: form.advanced,
                            onChanged: (value) =>
                                form.change(() => form.advanced = value),
                          ),
                          if (form.advanced) ...[
                            section('Affirmations'),
                            timeTiles(
                              phraseTimes,
                              form.cravingMinutes,
                              (v) => form.cravingMinutes = v,
                            ),
                            section('Encouragement'),
                            timeTiles(
                              phraseTimes,
                              form.encouragementMinutes,
                              (v) => form.encouragementMinutes = v,
                            ),
                          ],
                        ],
                        9 => messages(form.encouragements, false),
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
              if (form.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 8,
                  ),
                  child: Text(
                    form.error!,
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
                          onPressed: form.saving ? null : saveDraft,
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
                          onPressed: form.saving ? null : form.next,
                          style: FilledButton.styleFrom(
                            backgroundColor: green,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Text(
                            form.saving
                                ? 'Saving…'
                                : form.step == 4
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
    final input = before ? form.affirmationInput : form.encouragementInput;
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
              onSubmitted: (_) => form.addMessage(values, input),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Add',
            onPressed: entries.length >= 5
                ? null
                : () => form.addMessage(values, input),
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
              onPressed: () => form.change(() {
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

  List<Widget> typeStep() => [
    option(
      'Build a habit',
      'Create a positive routine',
      Icons.trending_up_rounded,
      form.direction == 'build',
      () => form.change(() => form.direction = 'build'),
    ),
    option(
      'Quit a habit',
      'Leave an unwanted habit behind',
      Icons.block_rounded,
      form.direction == 'quit',
      () => form.change(() => form.direction = 'quit'),
    ),
    const SizedBox(height: 20),
    info(
      form.direction == 'build'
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
              onSelected: (_) => form.change(() => select(value)),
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
          color: form.color.withValues(alpha: .15),
          shape: BoxShape.circle,
        ),
        child: Icon(HabitStyle.icons[form.icon], size: 44, color: form.color),
      ),
    ),
    const SizedBox(height: 24),
    TextField(
      controller: form.name,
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
      initialValue: form.goal,
      onChanged: (v) => form.goal = v,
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
            selected: form.icon == entry.key,
            child: IconButton(
              tooltip: entry.key,
              onPressed: () => form.change(() => form.icon = entry.key),
              style: IconButton.styleFrom(
                backgroundColor: form.icon == entry.key
                    ? form.color.withValues(alpha: .14)
                    : Colors.white,
                side: BorderSide(
                  color: form.icon == entry.key
                      ? form.color
                      : const Color(0xffe5e9e7),
                ),
                padding: const EdgeInsets.all(14),
              ),
              icon: Icon(
                entry.value,
                color: form.icon == entry.key ? form.color : Colors.black45,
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
            selected: form.color == HabitStyle.colors[i],
            button: true,
            child: InkWell(
              onTap: () => form.change(() => form.color = HabitStyle.colors[i]),
              customBorder: const CircleBorder(),
              child: CircleAvatar(
                radius: 23,
                backgroundColor: HabitStyle.colors[i],
                child: form.color == HabitStyle.colors[i]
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
            selected: form.repeat == entry.key,
            onSelected: (_) => form.change(() => form.repeat = entry.key),
          ),
      ],
    ),
    if (form.repeat != 'daily') ...[
      const SizedBox(height: 20),
      TextField(
        controller: form.target,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: form.repeat == 'weekly'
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
          ...form.categories.where(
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
            selected: form.categories.contains(item),
            onSelected: (selected) => form.change(
              () => selected
                  ? form.categories.add(item)
                  : form.categories.remove(item),
            ),
          ),
        ActionChip(label: const Text('+ Custom'), onPressed: customCategory),
      ],
    ),
    const SizedBox(height: 20),
    info(
      form.repeat == 'weekly'
          ? 'Your weekly goal runs Monday to Sunday.'
          : form.direction == 'quit'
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
      form.change(() => form.categories.add(value));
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
            selected: form.reward == item.modeName,
            onSelected: () => form.change(() => form.reward = item.modeName),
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
      controller: form.stacking,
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
      value: form.reminder,
      onChanged: form.remindersSupported ? form.enableReminder : null,
    ),
    if (!form.remindersSupported)
      info('Daily notifications are available on Android and iOS.'),
    if (form.reminder) ...[
      const SizedBox(height: 24),
      Text(
        TimeOfDay(
          hour: form.reminderMinutes ~/ 60,
          minute: form.reminderMinutes % 60,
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
            form.reminderMinutes ~/ 60,
            form.reminderMinutes % 60,
          ),
          onDateTimeChanged: (date) => form.change(
            () => form.reminderMinutes = date.hour * 60 + date.minute,
          ),
        ),
      ),
    ],
    const SizedBox(height: 24),
    info(
      'Ready to start ${form.name.text.trim()}? Your habit and chosen reward will appear on the home page.',
    ),
  ];
}
