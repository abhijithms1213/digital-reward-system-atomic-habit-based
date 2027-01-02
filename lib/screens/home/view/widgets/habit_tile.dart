import 'dart:math' as math;
import 'package:drewardsystem/core/theme/colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:drewardsystem/screens/home/model/home_snapshot.dart';
import 'package:drewardsystem/core/constants/habit_style.dart';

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
    const accents = [
      Color(0xfff5b521), // gold
      Color(0xffa84dff), // purple
      AppColors.primary,
      Color(0xfff77913), // orange
    ];
    final accent = model.color is int
        ? Color(model.color as int)
        : accents[index % accents.length];
    final icon =
        HabitStyle.icons[model.icon] ??
        switch (model.base) {
          'reading' => Icons.menu_book_outlined,
          'workout' => Icons.fitness_center_rounded,
          'Dev' => Icons.code_rounded,
          'med' => Icons.spa_outlined,
          'morning' => Icons.wb_sunny_outlined,
          'night' => Icons.nightlight_outlined,
          _ => Icons.emoji_events_rounded,
        };
    final lower = model.name.toLowerCase();
    final art = _artFor(model.base, lower);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: .85),
            Color.alphaBlend(accent.withValues(alpha: .07), Colors.white),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: .09),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned(
              right: 0,
              bottom: 0,
              width: 170,
              height: 108,
              child: ExcludeSemantics(
                child: CustomPaint(painter: _ArtPainter(art, accent)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _header(context, accent, icon),
                  if (model.hasSummary) ..._summary(context),
                  const SizedBox(height: 12),
                  _week(context, accent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Match by habit type or name, otherwise rotate the nature scenes.
  _Art _artFor(String? base, String name) {
    bool has(List<String> words) => words.any(name.contains);
    if (base == 'med' || has(['meditat', 'yoga'])) return _Art.stones;
    if (base == 'reading' || has(['read', 'study'])) return _Art.books;
    if (base == 'workout' || has(['gym', 'workout', 'exercise'])) {
      return _Art.dumbbell;
    }
    if (base == 'morning' || has(['morning', 'wake'])) return _Art.sun;
    if (base == 'night' || has(['night', 'sleep'])) return _Art.moon;
    if (has(['water', 'drink', 'swim'])) return _Art.water;
    return const [_Art.plant, _Art.flowers, _Art.mountains][index % 3];
  }

  Widget _header(BuildContext context, Color accent, IconData icon) {
    final name = model.name;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              accent.withValues(alpha: .22),
              Colors.white,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: .28),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: accent, size: 27),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xffffead3),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 15,
                      color: Color(0xfff77913),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${model.streak}',
                      semanticsLabel: 'Streak ${model.streak}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xfff77913),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: model.done
              ? 'Completed today. Open reward for $name'
              : 'Open reward for $name',
          child: FilledButton(
            onPressed: open,
            onLongPress: reset,
            style: FilledButton.styleFrom(
              backgroundColor: model.done
                  ? const Color(0xffe7f5ee)
                  : AppColors.primary,
              foregroundColor: model.done
                  ? AppColors.primaryDark
                  : Colors.white,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
              elevation: 3,
              shadowColor: AppColors.primary.withValues(alpha: .5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                model.done
                    ? SizedBox.shrink()
                    : Text(
                        'Go to',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                model.done ? SizedBox.shrink() : const SizedBox(width: 5),
                Icon(
                  model.done
                      ? Icons.check_rounded
                      : Icons.arrow_forward_rounded,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          width: 30,
          height: 40,
          child: PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppColors.textSecondary,
            ),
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
    );
  }

  List<Widget> _summary(BuildContext context) {
    final style = GoogleFonts.inter(
      fontSize: 12,
      color: AppColors.textSecondary,
    );
    return [
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          model.summary((time) => time.format(context)),
          style: style,
        ),
      ),
      if (model.canLog)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: logProgress,
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryDark),
            icon: const Icon(Icons.add_chart, size: 16),
            label: Text('Log progress · ${model.amount}'),
          ),
        ),
    ];
  }

  Widget _week(BuildContext context, Color accent) {
    final dates = MaterialLocalizations.of(context);
    return Row(
      children: [
        for (final day in model.days)
          Expanded(
            child: Semantics(
              label: '${model.name} ${model.dayKey(day)}',
              checked: model.isChecked(day),
              enabled: model.canCheck(day),
              onTap: model.canCheck(day)
                  ? () => check(day, !model.isChecked(day))
                  : null,
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: model.canCheck(day)
                    ? () => check(day, !model.isChecked(day))
                    : null,
                child: Column(
                  children: [
                    Text(
                      dates.narrowWeekdays[day.weekday % 7],
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    _dayBox(day, accent),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _dayBox(DateTime day, Color accent) {
    final checked = model.isChecked(day);
    final isToday = day == model.today;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: checked ? accent : Colors.white.withValues(alpha: .65),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: checked || isToday ? accent : const Color(0xffd3d9e2),
          width: isToday && !checked ? 2 : 1.5,
        ),
        boxShadow: [
          if (checked)
            BoxShadow(color: accent.withValues(alpha: .35), blurRadius: 9),
        ],
      ),
      child: Text(
        '${day.day}',
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: checked || isToday ? FontWeight.w700 : FontWeight.w500,
          color: checked
              ? Colors.white
              : isToday
              ? accent
              : AppColors.textPrimary,
        ),
      ),
    );
  }
}

enum _Art {
  plant,
  flowers,
  mountains,
  stones,
  books,
  dumbbell,
  sun,
  moon,
  water,
}

/// Hill with a small illustration, drawn in code so no image assets are needed.
class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.art, this.accent);
  final _Art art;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final soft = Paint()..color = accent.withValues(alpha: .10);
    canvas.drawPath(
      Path()
        ..moveTo(0, h)
        ..cubicTo(w * .35, h * .55, w * .55, h * .2, w, h * .32)
        ..lineTo(w, h)
        ..close(),
      soft,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * .25, h)
        ..cubicTo(w * .5, h * .5, w * .75, h * .35, w, h * .48)
        ..lineTo(w, h)
        ..close(),
      soft,
    );

    final leafColor = art == _Art.stones
        ? const Color(0xffb7a3e0)
        : const Color(0xff7fc79a);
    void leaf(double x, double y, double angle, double length) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawPath(
        Path()
          ..quadraticBezierTo(length * .5, -length * .35, length, 0)
          ..quadraticBezierTo(length * .5, length * .35, 0, 0),
        Paint()..color = leafColor.withValues(alpha: .85),
      );
      canvas.restore();
    }

    // Sprig on the right edge.
    for (var i = 0; i < 3; i++) {
      final y = h * .34 - i * 8;
      leaf(w - 20, y, -math.pi + .6, 14);
      leaf(w - 20, y, -.6, 14);
    }
    leaf(w - 20, h * .17, -math.pi / 2, 14);

    if (art == _Art.stones) {
      const widths = [34.0, 27.0, 19.0, 12.0];
      for (var i = 0; i < widths.length; i++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w - 48, h * .37 - i * 7.5),
            width: widths[i],
            height: 9,
          ),
          Paint()..color = const Color(0xff7d6b9e),
        );
      }
    } else if (art == _Art.books) {
      void book(double x, double y, double width, Color color) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, width, 9),
            const Radius.circular(2),
          ),
          Paint()..color = color,
        );
        canvas.drawRect(
          Rect.fromLTWH(x + 5, y + 2, width - 5, 5),
          Paint()..color = const Color(0xfffff3dc),
        );
      }

      book(w - 66, h * .33, 38, const Color(0xff4f7f8c));
      book(w - 62, h * .33 - 10, 32, const Color(0xff6fa878));
    } else if (art == _Art.flowers) {
      void flower(double x, double y, Color color) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, h * .40),
          Paint()
            ..color = leafColor
            ..strokeWidth = 2,
        );
        for (var i = 0; i < 5; i++) {
          final a = i * math.pi * 2 / 5;
          canvas.drawCircle(
            Offset(x + math.cos(a) * 4, y + math.sin(a) * 4),
            3.5,
            Paint()..color = color,
          );
        }
        canvas.drawCircle(
          Offset(x, y),
          2.5,
          Paint()..color = const Color(0xfff5b521),
        );
      }

      flower(w - 58, h * .24, const Color(0xfff59ab5));
      flower(w - 42, h * .13, const Color(0xffc99bff));
    } else if (art == _Art.mountains) {
      void peak(double x, double width, double height, Color color) {
        canvas.drawPath(
          Path()
            ..moveTo(x, h * .40)
            ..lineTo(x + width / 2, h * .40 - height)
            ..lineTo(x + width, h * .40)
            ..close(),
          Paint()..color = color,
        );
      }

      peak(w - 85, 48, 30, const Color(0xff8fcfc0));
      peak(w - 63, 40, 22, const Color(0xff4f9e8c));
    } else if (art == _Art.dumbbell) {
      final paint = Paint()..color = const Color(0xff65758b);
      void block(double x, double y, double width, double height) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, width, height),
            const Radius.circular(2),
          ),
          paint,
        );
      }

      block(w - 66, h * .28, 34, 5);
      block(w - 70, h * .21, 7, 19);
      block(w - 36, h * .21, 7, 19);
    } else if (art == _Art.sun) {
      final center = Offset(w - 52, h * .28);
      final paint = Paint()
        ..color = const Color(0xfff5b521)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(center, 9, paint);
      for (var i = 0; i < 8; i++) {
        final d = Offset.fromDirection(i * math.pi / 4);
        canvas.drawLine(center + d * 13, center + d * 17, paint);
      }
    } else if (art == _Art.moon) {
      final paint = Paint()..color = const Color(0xff8f79c8);
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addOval(
            Rect.fromCircle(center: Offset(w - 52, h * .23), radius: 13),
          ),
          Path()..addOval(
            Rect.fromCircle(center: Offset(w - 45, h * .19), radius: 12),
          ),
        ),
        paint,
      );
      canvas.drawCircle(Offset(w - 76, h * .18), 2, paint);
      canvas.drawCircle(Offset(w - 68, h * .33), 1.5, paint);
    } else if (art == _Art.water) {
      void drop(double x, double y, double r) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y - r * 2)
            ..quadraticBezierTo(x + r * 1.5, y, x, y + r)
            ..quadraticBezierTo(x - r * 1.5, y, x, y - r * 2),
          Paint()..color = const Color(0xff5bbbe8),
        );
      }

      drop(w - 54, h * .29, 9);
      drop(w - 72, h * .34, 5);
    } else {
      leaf(w - 40, h * .37, -math.pi / 2 - .5, 20);
      leaf(w - 40, h * .37, -math.pi / 2 + .5, 17);
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art || old.accent != accent;
}
