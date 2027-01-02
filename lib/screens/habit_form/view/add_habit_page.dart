import 'package:drewardsystem/core/theme/theme.dart';
import 'package:drewardsystem/screens/home/view/widgets/home_ui.dart';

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
  static const green = AppColors.primary;
  static const line = Color(0xffdcefe8);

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

  BoxDecoration card({Color color = Colors.white, Color border = line}) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: .08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
      child: Theme(
        data: theme.copyWith(
          chipTheme: theme.chipTheme.copyWith(
            backgroundColor: Colors.white,
            selectedColor: AppColors.mint,
            checkmarkColor: AppColors.primaryDark,
            side: const BorderSide(color: line),
            shape: const StadiumBorder(),
          ),
        ),
        child: HomeBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded),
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
              title: Text(
                widget.editId == null ? 'New habit' : 'Edit habit',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Text(
                    '${form.position + 1} / ${form.flow.length}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            body: SafeArea(child: body()),
          ),
        ),
      ),
    );
  }

  Widget body() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Row(
            children: List.generate(
              form.flow.length,
              (index) => Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: index <= form.position ? green : AppColors.mint,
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
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  titles[form.step],
                  style: const TextStyle(
                    fontSize: 28,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 24),
                ...switch (form.step) {
                  0 => typeStep(),
                  5 => challengeStep(),
                  7 => messages(form.affirmations, true),
                  8 => timingStep(),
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
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.error_rounded, color: AppTheme.danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    form.error!,
                    style: const TextStyle(color: AppTheme.danger),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: form.saving ? null : saveDraft,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryDark,
                    side: const BorderSide(color: AppColors.mint, width: 1.5),
                    minimumSize: const Size.fromHeight(54),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Save draft'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: form.saving ? null : form.next,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  child: Text(
                    form.saving
                        ? 'Saving…'
                        : form.step == 4
                        ? 'Save habit'
                        : 'Continue',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget field({
    Key? key,
    TextEditingController? controller,
    String? initialValue,
    required String label,
    String? hint,
    required IconData icon,
    int? maxLength,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: BorderSide(color: color, width: 1.8),
    );
    return DecoratedBox(
      key: ValueKey('box-$label'),
      decoration: card(border: Colors.transparent),
      child: TextFormField(
        key: key,
        controller: controller,
        initialValue: initialValue,
        maxLength: maxLength,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.sentences,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          counterText: '',
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 18),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(10),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 20, color: AppColors.primaryDark),
            ),
          ),
          suffixIcon: suffix,
          enabledBorder: border(line),
          focusedBorder: border(green),
        ),
      ),
    );
  }

  Widget option(
    String title,
    String subtitle,
    IconData symbol,
    bool selected,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DecoratedBox(
        decoration: card(
          color: selected ? const Color(0xffe3faf2) : Colors.white,
          border: selected ? green : line,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            onTap: onTap,
            selected: selected,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            leading: Icon(symbol, color: green, size: 32),
            title: Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            trailing: Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? green : Colors.black26,
            ),
          ),
        ),
      ),
    );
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
    const SizedBox(height: 12),
    info(
      form.direction == 'build'
          ? 'Tick off each day you complete your habit to build your streak.'
          : 'Tick off each day you avoid the habit to build your streak.',
    ),
  ];

  List<Widget> challengeStep() => [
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
          ? () => form.change(() => form.challenge = false)
          : () {},
    ),
  ];

  List<Widget> messages(List<String> values, bool before) {
    final input = before ? form.affirmationInput : form.encouragementInput;
    final entries = values.where((value) => value.trim().isNotEmpty).toList();
    final full = entries.length >= 5;
    final accent = before ? const Color(0xffa84dff) : const Color(0xfff77913);
    final icon = before ? Icons.auto_awesome_rounded : Icons.bolt_rounded;
    return [
      info(
        before
            ? 'Write up to five positive things you look forward to. For example, “I feel calmer after I meditate.”'
            : 'Write up to five encouraging words or short phrases for yourself.',
      ),
      const SizedBox(height: 18),
      field(
        controller: input,
        label: before ? 'Add affirmation' : 'Add encouragement',
        hint: 'Type a sentence',
        icon: icon,
        maxLength: 120,
        onSubmitted: (_) => form.addMessage(values, input),
        suffix: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: IconButton.filled(
            tooltip: 'Add',
            style: IconButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
            ),
            onPressed: full ? null : () => form.addMessage(values, input),
            icon: const Icon(Icons.add_rounded),
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text(
        full ? 'All five added' : '${entries.length} of 5 added',
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
      const SizedBox(height: 10),
      for (var i = 0; i < entries.length; i++)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
          decoration: card(
            color: Color.alphaBlend(
              accent.withValues(alpha: .09),
              Colors.white,
            ),
            border: accent.withValues(alpha: .25),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: accent.withValues(alpha: .16),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  '“${entries[i]}”',
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Remove',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () => form.change(() {
                  final index = values.indexOf(entries[i]);
                  if (index >= 0) values[index] = '';
                }),
              ),
            ],
          ),
        ),
      if (entries.isEmpty)
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(icon, size: 44, color: accent.withValues(alpha: .5)),
              const SizedBox(height: 8),
              const Text(
                'Your words will appear here.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> timingStep() => [
    section('Task time'),
    timeTiles(taskTimes, form.minutes, (v) => form.minutes = v),
    const SizedBox(height: 16),
    DecoratedBox(
      decoration: card(),
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          title: const Text('Advanced timing'),
          value: form.advanced,
          onChanged: (value) => form.change(() => form.advanced = value),
        ),
      ),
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
              onSelected: (_) => form.change(() => select(value)),
            ),
        ],
      );

  Widget section(String title) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 12),
    child: Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  );

  Widget info(String text) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.mint.withValues(alpha: .4),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.lightbulb_outline_rounded,
          color: AppColors.primaryDark,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ),
      ],
    ),
  );

  List<Widget> nameStep() => [
    Center(
      child: CircleAvatar(
        radius: 48,
        backgroundColor: form.color.withValues(alpha: .16),
        child: Icon(HabitStyle.icons[form.icon], size: 44, color: form.color),
      ),
    ),
    const SizedBox(height: 24),
    field(
      controller: form.name,
      label: 'Habit name',
      hint: 'e.g., Morning run, Read books',
      icon: Icons.edit_rounded,
      maxLength: 60,
    ),
    section('Goal · Recommended'),
    field(
      key: const ValueKey('goal'),
      initialValue: form.goal,
      onChanged: (v) => form.goal = v,
      label: 'Your goal (optional)',
      icon: Icons.flag_outlined,
      maxLength: 160,
    ),
    section('Select icon'),
    Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final entry in HabitStyle.icons.entries)
          IconButton(
            tooltip: entry.key,
            isSelected: form.icon == entry.key,
            onPressed: () => form.change(() => form.icon = entry.key),
            style: IconButton.styleFrom(
              backgroundColor: form.icon == entry.key
                  ? form.color.withValues(alpha: .16)
                  : Colors.white,
              side: BorderSide(
                color: form.icon == entry.key ? form.color : line,
              ),
              padding: const EdgeInsets.all(14),
            ),
            icon: Icon(
              entry.value,
              color: form.icon == entry.key
                  ? form.color
                  : AppColors.textSecondary,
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

  List<Widget> trackingStep() {
    const defaults = [
      'Art', 'Finances', 'Fitness', 'Health', 'Nutrition', 'Social', //
      'Study', 'Work', 'Morning', 'Day', 'Evening', 'Other',
    ];
    return [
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
        field(
          controller: form.target,
          keyboardType: TextInputType.number,
          label: form.repeat == 'weekly'
              ? 'Days per week (1–7)'
              : 'Times per day',
          icon: Icons.repeat_rounded,
        ),
      ],
      section('Categories'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final item in [
            ...defaults,
            ...form.categories.where((item) => !defaults.contains(item)),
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
  }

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
          FilledButton(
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
    info('Tap to select. Hold an animation to preview it; release to stop.'),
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
    info('Attach this habit to something you already do every day.'),
    const SizedBox(height: 18),
    field(
      controller: form.stacking,
      label: 'Habit stacking (Recommended)',
      hint: 'After morning tea, I will do this habit',
      icon: Icons.link_rounded,
      maxLength: 120,
    ),
  ];

  List<Widget> reminderStep() => [
    DecoratedBox(
      decoration: card(),
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile.adaptive(
          title: const Text('Daily reminder'),
          subtitle: const Text('A gentle nudge for your routine.'),
          activeColor: green,
          value: form.reminder,
          onChanged: form.remindersSupported ? form.enableReminder : null,
        ),
      ),
    ),
    if (!form.remindersSupported)
      info('Daily notifications are available on Android and iOS.'),
    if (form.reminder) ...[
      const SizedBox(height: 18),
      Container(
        decoration: card(),
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Text(
              TimeOfDay(
                hour: form.reminderMinutes ~/ 60,
                minute: form.reminderMinutes % 60,
              ).format(context),
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            SizedBox(
              height: 180,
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
        ),
      ),
    ],
    const SizedBox(height: 20),
    info(
      'Ready to start ${form.name.text.trim()}? Your habit and chosen reward will appear on the home page.',
    ),
  ];
}
