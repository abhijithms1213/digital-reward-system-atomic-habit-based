import 'package:flutter/material.dart';
import 'package:drewardsystem/screens/home/model/home_snapshot.dart';
import 'package:drewardsystem/screens/tracker/habit_style.dart';

class HabitTile extends StatelessWidget {
  const HabitTile({
    super.key,
    required this.model,
    required this.index,
    required this.open,
    required this.reset,
    required this.edit,
    required this.settings,
    required this.remove,
    required this.logProgress,
    required this.check,
  });
  final HabitTileModel model;
  final int index;
  final VoidCallback open, reset, edit, settings, remove, logProgress;
  final void Function(DateTime, bool) check;

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    final today = model.today;
    final days = model.days;
    final name = model.name;
    final done = model.done;
    final streak = model.streak;
    const green = Color(0xff00b96b);

    const accents = [
      Color(0xffd78951),
      Color(0xffe47b68),
      Color(0xff8f79c8),
      Color(0xff4c9b87),
      Color(0xff669bd1),
    ];

    final accent = model.color is int
        ? Color(model.color as int)
        : accents[index % accents.length];
    final base = model.base;
    final icon =
        HabitStyle.icons[model.icon] ??
        switch (base) {
          'reading' => Icons.auto_stories_rounded,
          'workout' => Icons.fitness_center_rounded,
          'Dev' => Icons.code_rounded,
          'med' => Icons.spa_rounded,
          'morning' => Icons.wb_sunny_rounded,
          'night' => Icons.nightlight_round,
          _ => Icons.emoji_events_rounded,
        };

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: .35)),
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
                onLongPress: reset,
                child: Semantics(
                  label: 'Done $name',
                  onTap: open,
                  excludeSemantics: true,
                  button: true,
                  child: Tooltip(
                    message: 'Open reward for $name',
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: done ? green : const Color(0xffeef5f1),
                        foregroundColor: done
                            ? Colors.white
                            : const Color(0xff318562),
                        minimumSize: const Size(48, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: open,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.arrow_right_alt, size: 24),
                          Text('Goto', style: TextStyle(fontSize: 10)),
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
                      edit();
                    } else if (action == 'Additional settings') {
                      settings();
                    } else if (action == 'Delete') {
                      remove();
                    }
                  },
                  itemBuilder: (_) => [
                    for (final action in [
                      'Edit',
                      if (model.hasSettings) 'Additional settings',
                      if (model.canDelete) 'Delete',
                    ])
                      PopupMenuItem(value: action, child: Text(action)),
                  ],
                ),
              ),
            ],
          ),
          if (model.hasSummary) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                model.summary((time) => time.format(context)),
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
            if (model.canLog)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: logProgress,
                  icon: const Icon(Icons.add_chart, size: 16),
                  label: Text('Log progress · ${model.amount}'),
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
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: day == today ? accent : Colors.transparent,
                          ),
                        ),
                        child: Checkbox(
                          semanticLabel: '$name ${model.dayKey(day)}',
                          value: model.isChecked(day),
                          activeColor: accent,
                          side: BorderSide(color: accent.withValues(alpha: .3)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          onChanged: model.canCheck(day)
                              ? (value) => check(day, value!)
                              : null,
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
  }
}
