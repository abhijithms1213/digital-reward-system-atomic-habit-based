import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import '../viewmodel/quick_goals_controller.dart';

String _date(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatShortMonthDay(date);

String _time(BuildContext context, int minutes) =>
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);

class QuickGoalsPage extends StatefulWidget {
  const QuickGoalsPage({super.key, this.controller, this.completed = false});
  final QuickGoalsController? controller; // already loaded, if given
  final bool completed;

  @override
  State<QuickGoalsPage> createState() => _QuickGoalsPageState();
}

class _QuickGoalsPageState extends State<QuickGoalsPage> {
  late final goals = widget.controller ?? QuickGoalsController();
  late Future<void> loading = widget.controller == null
      ? goals.load()
      : Future.value();

  // Redraws every minute so "time left" stays correct.
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  // For example "Today, 11:00 AM" and "1h 30m left".
  (String, String) dueText(DateTime due, int? end) {
    final now = DateTime.now();
    // UTC dates, so daylight saving can't skew the day count.
    final days = DateTime.utc(
      due.year,
      due.month,
      due.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    final day = switch (days) {
      0 => 'Today',
      1 => 'Tomorrow',
      -1 => 'Yesterday',
      _ => _date(context, due),
    };
    final label = end == null ? day : '$day, ${_time(context, end)}';
    final minutes = end == null ? null : end - (now.hour * 60 + now.minute);
    final String left;
    if (days < 0 || (days == 0 && minutes != null && minutes <= 0)) {
      left = 'Overdue';
    } else if (days > 0) {
      left = days == 1 ? '1 day left' : '$days days left';
    } else if (minutes == null) {
      left = 'Ends today';
    } else {
      final hours = minutes ~/ 60;
      left = hours == 0
          ? '${minutes}m left'
          : '${hours}h ${minutes % 60}m left';
    }
    return (label, left);
  }

  Widget dueInfo(DateTime due, int? end, bool done) {
    final (label, left) = dueText(due, end);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label),
        if (!done)
          Text(
            left,
            style: TextStyle(
              fontSize: 12,
              color: left == 'Overdue'
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
      ],
    );
  }

  Future<void> edit([int? id]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _GoalEditor(goals: goals, id: id),
      ),
    );
    if (mounted && saved == true) setState(() {});
  }

  Future<void> openCompleted() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuickGoalsPage(controller: goals, completed: true),
      ),
    );
    if (mounted) setState(() {});
  }

  Timer? _snackTimer;

  Future<void> check(int id, bool value, [int? index]) async {
    // Remember how it was, for Undo.
    final title = goals.title(id);
    final before = goals.tasks(id);
    final wasDone = goals.complete(id);
    final due = goals.deadline(id);
    final start = goals.start(id);
    final end = goals.end(id);
    try {
      await goals.check(id, value, index: index);
    } catch (_) {
      showMessage('Could not save progress.');
      return;
    }
    if (!mounted) return;
    setState(() {});
    if (!value) return;
    final goalDone = goals.complete(id) && !wasDone;
    showMessage(
      goalDone
          ? 'Goal completed: $title'
          : 'Task completed: ${index == null ? title : before[index]['text']}',
      onUndo: () async {
        try {
          await goals.save(
            title,
            before,
            id: id,
            deadline: due,
            start: start,
            end: end,
            done: wasDone,
          );
        } catch (_) {
          showMessage('Could not undo.');
        }
        if (mounted) setState(() {});
      },
    );
  }

  void showMessage(String message, {VoidCallback? onUndo}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    _snackTimer?.cancel();
    messenger.hideCurrentSnackBar();
    final snack = messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        action: onUndo == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: onUndo),
      ),
    );
    // Closes after 5 seconds, even with an Undo button.
    _snackTimer = Timer(const Duration(seconds: 5), snack.close);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.completed ? 'Completed goals' : 'Quick goals'),
    ),
    body: FutureBuilder<void>(
      future: loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() => loading = goals.load()),
              child: const Text('Could not load goals. Retry'),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final ids = goals.ids
            .where((id) => goals.complete(id) == widget.completed)
            .toList();
        return SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ids.isEmpty
                    ? Center(
                        child: Text(
                          widget.completed
                              ? 'No completed goals yet.'
                              : 'Add a quick goal and plan each day.',
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(12),
                        children: [for (final id in ids) card(id)],
                      ),
              ),
              if (!widget.completed)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: openCompleted,
                        icon: const Icon(Icons.task_alt),
                        label: const Text('Completed goals'),
                      ),
                      FilledButton.icon(
                        onPressed: () => edit(),
                        icon: const Icon(Icons.add),
                        label: const Text('Add quick goal'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );

  Widget card(int id) {
    final due = goals.deadline(id);
    return Card(
      key: ValueKey(id),
      clipBehavior: Clip.antiAlias, // keeps the highlight inside the corners
      child: Column(
        children: [
          ListTile(
            // Highlights the goal so it stands out from its tasks.
            tileColor: Theme.of(context).colorScheme.primary.withAlpha(35),
            leading: Checkbox(
              value: goals.complete(id),
              onChanged: (v) => check(id, v!),
            ),
            title: Text(
              goals.title(id),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (due != null)
                  dueInfo(due, goals.end(id), goals.complete(id)),
                IconButton(
                  tooltip: 'Edit goal',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => edit(id),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          for (final (i, task) in goals.tasks(id).indexed)
            CheckboxListTile(
              value: task['done'],
              onChanged: (v) => check(id, v!, i),
              title: Text(task['text']),
              // Checkbox on the left, due date and time on the right.
              controlAffinity: ListTileControlAffinity.leading,
              secondary: dueInfo(task['day'], task['end'], task['done']),
            ),
        ],
      ),
    );
  }
}

class _Task {
  _Task(this.day, {String text = '', this.start, this.end, this.done = false})
    : text = TextEditingController(text: text);
  final TextEditingController text;
  final focus = FocusNode();
  DateTime day;
  int? start, end;
  bool done;
  bool expanded = false; // time slots shown
}

// One undo step. Typed text stays inside each _Task, so undo never erases it.
typedef _Snapshot = ({
  DateTime? deadline,
  int? start,
  int? end,
  List<({_Task task, DateTime day, int? start, int? end})> tasks,
});

class _GoalEditor extends StatefulWidget {
  const _GoalEditor({required this.goals, this.id});
  final QuickGoalsController goals;
  final int? id;

  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  static const maxAutoTasks = 7;

  late String title = widget.id == null ? '' : widget.goals.title(widget.id!);
  DateTime? deadline;
  List<_Task> tasks = [];
  // The goal's own optional time, used when it's due on that day.
  late final goalTime = _newTask(today);
  final _all = <_Task>{}; // everything to dispose, including undone tasks
  final _undo = <_Snapshot>[];
  final _redo = <_Snapshot>[];
  Timer? _snackTimer;
  bool saving = false;
  String? error;

  DateTime get today => DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    if (widget.id == null) return;
    deadline = widget.goals.deadline(widget.id!);
    goalTime
      ..day = deadline ?? today
      ..start = widget.goals.start(widget.id!)
      ..end = widget.goals.end(widget.id!);
    for (final t in widget.goals.tasks(widget.id!)) {
      tasks.add(
        _newTask(
          t['day'],
          text: t['text'],
          start: t['start'],
          end: t['end'],
          done: t['done'],
        ),
      );
    }
  }

  _Task _newTask(
    DateTime day, {
    String text = '',
    int? start,
    int? end,
    bool done = false,
  }) {
    final task = _Task(day, text: text, start: start, end: end, done: done);
    _all.add(task);
    return task;
  }

  @override
  void dispose() {
    for (final task in _all) {
      task.text.dispose();
      task.focus.dispose();
    }
    super.dispose();
  }

  _Snapshot _snapshot() => (
    deadline: deadline,
    start: goalTime.start,
    end: goalTime.end,
    tasks: [
      for (final t in tasks) (task: t, day: t.day, start: t.start, end: t.end),
    ],
  );

  void _restore(_Snapshot snapshot) {
    deadline = snapshot.deadline;
    goalTime
      ..start = snapshot.start
      ..end = snapshot.end;
    tasks = [
      for (final s in snapshot.tasks)
        s.task
          ..day = s.day
          ..start = s.start
          ..end = s.end,
    ];
  }

  // Every undoable change goes through here.
  void _change(VoidCallback action) {
    _hideSnack();
    setState(() {
      _undo.add(_snapshot());
      _redo.clear();
      action();
      error = null;
    });
  }

  void undo() => _travel(_undo, _redo);
  void redo() => _travel(_redo, _undo);

  void _travel(List<_Snapshot> from, List<_Snapshot> to) {
    if (from.isEmpty) return;
    _hideSnack();
    setState(() {
      to.add(_snapshot());
      _restore(from.removeLast());
    });
  }

  void _hideSnack() {
    if (_snackTimer == null) return;
    _snackTimer!.cancel();
    _snackTimer = null;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

  void _showUndo(String message) {
    final snack = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (mounted) undo();
          },
        ),
      ),
    );
    // A snackbar with a button may stay open, so close it after 5 seconds.
    _snackTimer = Timer(const Duration(seconds: 5), snack.close);
  }

  Future<DateTime?> pickDate(DateTime initial, DateTime first, String help) =>
      showDatePicker(
        context: context,
        initialDate: initial.isBefore(first) ? first : initial,
        firstDate: first,
        lastDate: DateTime(2100),
        helpText: help,
      );

  // The deadline can't be earlier than a task the user has filled in.
  DateTime get firstDeadline {
    var first = today;
    for (final t in tasks) {
      if (t.text.text.trim().isNotEmpty && t.day.isAfter(first)) first = t.day;
    }
    return first;
  }

  Future<void> pickDeadline() async {
    final date = await pickDate(
      deadline ?? today,
      firstDeadline,
      'Goal deadline',
    );
    if (mounted && date != null) setDeadline(date);
  }

  // Back-to-back slots, the first starting 30 minutes from now.
  List<(int, int)> get slots {
    final now = TimeOfDay.now();
    final first = now.hour * 60 + now.minute + 30;
    const lastMinute = 23 * 60 + 59;
    return [
      for (var i = 0; i < 5; i++)
        // The last slot of the night is cut off at 11:59 PM.
        if (first + i * 60 < lastMinute)
          (first + i * 60, min(first + i * 60 + 60, lastMinute)),
    ];
  }

  void setDeadline(DateTime date) {
    // Tapping today again is allowed, to bring back a removed task.
    if (date == deadline && date != today) return;
    if (date == deadline && tasks.any((t) => t.day == today)) return;
    var added = 0;
    _change(() {
      deadline = date;
      if (date == today) goalTime.day = today;
      // Drop empty tasks that now fall after the deadline.
      tasks.removeWhere(
        (t) => t.text.text.trim().isEmpty && t.day.isAfter(date),
      );
      if (date == today && !tasks.any((t) => t.day == today)) {
        tasks.add(_newTask(today));
        added++;
      } else if (date.isAfter(today)) {
        // One task per day from today, 7 days at most.
        for (var i = 0; i < maxAutoTasks; i++) {
          // Built this way so daylight saving can't shift the date.
          final day = DateTime(today.year, today.month, today.day + i);
          if (day.isAfter(date)) break;
          if (tasks.any((t) => DateUtils.isSameDay(t.day, day))) continue;
          tasks.add(_newTask(day));
          added++;
        }
        tasks.sort((a, b) => a.day.compareTo(b.day));
      }
    });
    if (added > 0) {
      _showUndo(added == 1 ? 'Added 1 task' : 'Added $added daily tasks');
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && tasks.isNotEmpty) tasks.first.focus.requestFocus();
    });
  }

  void addTask() {
    final task = _newTask(today.isAfter(deadline!) ? deadline! : today);
    _change(() => tasks.add(task));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) task.focus.requestFocus();
    });
  }

  void removeTask(_Task task) {
    _change(() => tasks.remove(task));
    _showUndo('Task removed');
  }

  Future<void> pickTaskDay(_Task task) async {
    final first = task.day.isBefore(today) ? task.day : today;
    final date = await pickDate(task.day, first, 'Task date');
    if (!mounted || date == null || date == task.day) return;
    final extend = deadline == null || date.isAfter(deadline!);
    _change(() {
      task.day = date;
      if (extend) deadline = date;
    });
    if (extend) _showUndo('Deadline extended to ${_date(context, date)}');
  }

  Future<void> pickTime(_Task task) async {
    final from = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Start time',
    );
    if (!mounted || from == null) return;
    final to = await showTimePicker(
      context: context,
      initialTime: from,
      helpText: 'End time',
    );
    if (!mounted || to == null) return;
    final a = from.hour * 60 + from.minute, b = to.hour * 60 + to.minute;
    if (b <= a) {
      setState(() => error = 'Choose an end time after the start time.');
      return;
    }
    _change(() {
      task.start = a;
      task.end = b;
    });
  }

  Future<void> save() async {
    if (title.trim().isEmpty || deadline == null) {
      setState(() => error = 'Enter a goal and choose a deadline.');
      return;
    }
    _hideSnack();
    setState(() => saving = true);
    // Empty tasks are not stored.
    final plan = <Map>[
      for (final t in tasks)
        if (t.text.text.trim().isNotEmpty)
          {
            'text': t.text.text.trim(),
            'day': t.day,
            'start': t.start,
            'end': t.end,
            'done': t.done,
          },
    ];
    try {
      await widget.goals.save(
        title.trim(),
        plan,
        id: widget.id,
        deadline: deadline,
        start: goalTime.day == deadline ? goalTime.start : null,
        end: goalTime.day == deadline ? goalTime.end : null,
        done: widget.id != null && widget.goals.complete(widget.id!),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Could not save your goal. Please try again.';
        });
      }
    }
  }

  Widget dayChip(int i) {
    final day = DateTime(today.year, today.month, today.day + i);
    return ChoiceChip(
      label: Text(switch (i) {
        0 => 'Today',
        1 => 'Tomorrow',
        _ => MaterialLocalizations.of(context).formatMediumDate(day),
      }),
      selected: deadline == day,
      onSelected: day.isBefore(firstDeadline) ? null : (_) => setDeadline(day),
    );
  }

  Widget timeChips(_Task task) {
    // Today: upcoming slots. Other days: common times of the day.
    final options = <(int, int)>[
      if (task.day == today)
        ...slots
      else
        for (final hour in const [7, 9, 12, 16, 19])
          (hour * 60, (hour + 1) * 60),
    ];
    final custom =
        task.start != null && !options.contains((task.start!, task.end!));
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        children: [
          if (custom) timeChip(task, task.start!, task.end!),
          for (final (start, end) in options) timeChip(task, start, end),
          ActionChip(
            label: const Text('Other time'),
            onPressed: () => pickTime(task),
          ),
        ],
      ),
    );
  }

  Widget timeChip(_Task task, int start, int end) => ChoiceChip(
    label: Text('${_time(context, start)} – ${_time(context, end)}'),
    selected: task.start == start && task.end == end,
    // Tapping the selected time again clears it.
    onSelected: (selected) => _change(() {
      task.start = selected ? start : null;
      task.end = selected ? end : null;
    }),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.id == null ? 'New quick goal' : 'Edit quick goal'),
      actions: [
        IconButton(
          tooltip: 'Undo',
          icon: const Icon(Icons.undo),
          onPressed: _undo.isEmpty || saving ? null : undo,
        ),
        IconButton(
          tooltip: 'Redo',
          icon: const Icon(Icons.redo),
          onPressed: _redo.isEmpty || saving ? null : redo,
        ),
      ],
    ),
    body: AbsorbPointer(
      absorbing: saving,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextFormField(
            initialValue: title,
            autofocus: widget.id == null,
            textInputAction: TextInputAction.next,
            onChanged: (v) => title = v,
            decoration: const InputDecoration(
              labelText: 'Goal',
              hintText: 'Post my video on social media',
            ),
          ),
          const SizedBox(height: 16),
          Text(
            deadline == null
                ? 'Choose deadline'
                : 'Deadline: ${_date(context, deadline!)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < 7; i++) dayChip(i),
              ActionChip(
                avatar: const Icon(Icons.calendar_today_outlined),
                label: const Text('Other date'),
                onPressed: pickDeadline,
              ),
            ],
          ),
          if (deadline == today) ...[
            const SizedBox(height: 16),
            Text(
              'Goal time (optional)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            timeChips(goalTime),
          ],
          const SizedBox(height: 16),
          Text(
            'Tasks (optional)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (final task in tasks) ...[
            Row(
              key: ObjectKey(task),
              children: [
                Expanded(
                  child: TextField(
                    controller: task.text,
                    focusNode: task.focus,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: 'Task'),
                  ),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  label: Text(_date(context, task.day)),
                  onPressed: () => pickTaskDay(task),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Remove task',
                  icon: const Icon(Icons.close),
                  onPressed: () => removeTask(task),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: task.expanded ? 'Hide time' : 'Add time (optional)',
                  color: task.start == null
                      ? null
                      : Theme.of(context).colorScheme.primary,
                  icon: Icon(
                    task.expanded ? Icons.expand_more : Icons.chevron_right,
                  ),
                  onPressed: () =>
                      setState(() => task.expanded = !task.expanded),
                ),
              ],
            ),
            if (task.expanded) timeChips(task),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: deadline == null ? null : addTask,
              icon: const Icon(Icons.add),
              label: const Text('Add task'),
            ),
          ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(onPressed: save, child: const Text('Save goal')),
        ],
      ),
    ),
  );
}
