import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppColors {
  static const primary = Color(0xff00c78b);
  static const primaryDark = Color(0xff00a875);
  static const background = Color(0xffe8f7f3);
  static const backgroundLight = Color(0xfff3f5fa);
  static const mint = Color(0xffbff3e1);
  static const textPrimary = Color(0xff10182d);
  static const textSecondary = Color(0xff526175);
  static const navIcon = Color(0xff548a83);
}

TextStyle _inter(double size, FontWeight weight, Color color) =>
    GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color);

/// Soft gradient behind the whole screen, with dark status bar icons.
class HomeBackground extends StatelessWidget {
  const HomeBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.backgroundLight, AppColors.background],
          ),
        ),
        child: child,
      ),
    );
  }
}

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.quickMode});
  final ValueNotifier<bool> quickMode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 18, 18),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '90days',
              style: _inter(
                30,
                FontWeight.w800,
                AppColors.textPrimary,
              ).copyWith(letterSpacing: -.8),
            ),
          ),
          Text(
            'QuickMode',
            style: _inter(14, FontWeight.w500, AppColors.textSecondary),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<bool>(
            valueListenable: quickMode,
            builder: (_, value, __) => Switch(
              value: value,
              activeTrackColor: AppColors.primary,
              activeColor: Colors.white,
              inactiveTrackColor: Colors.white,
              trackOutlineColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
              onChanged: (enabled) => quickMode.value = enabled,
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _glassPill() => BoxDecoration(
  color: Colors.white.withValues(alpha: .7),
  borderRadius: BorderRadius.circular(30),
  border: Border.all(color: Colors.white, width: 1.5),
  boxShadow: [
    BoxShadow(
      color: AppColors.primaryDark.withValues(alpha: .10),
      blurRadius: 16,
      offset: const Offset(0, 5),
    ),
  ],
);

class WeekSelector extends StatelessWidget {
  const WeekSelector({
    super.key,
    required this.label,
    required this.onPrevious,
    required this.onToday,
    this.onNext,
  });
  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onToday;
  final VoidCallback? onNext;

  Widget _arrow(IconData icon, String tooltip, VoidCallback? onPressed) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        color: AppColors.textSecondary,
        constraints: const BoxConstraints.tightFor(width: 40, height: 44),
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 24),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: _glassPill(),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _arrow(Icons.chevron_left_rounded, 'Previous week', onPrevious),
            Flexible(
              child: InkWell(
                onTap: onToday,
                customBorder: const StadiumBorder(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          size: 19,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          label,
                          style: _inter(
                            14,
                            FontWeight.w500,
                            AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _arrow(Icons.chevron_right_rounded, 'Next week', onNext),
          ],
        ),
      ),
    );
  }
}

class DraftsPill extends StatelessWidget {
  const DraftsPill({super.key, required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: _glassPill(),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.edit_note_rounded,
                  size: 22,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 6),
                Text(
                  'Drafts',
                  style: _inter(14, FontWeight.w500, AppColors.textPrimary),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 11,
                  backgroundColor: AppColors.mint,
                  child: Text(
                    '$count',
                    style: _inter(12, FontWeight.w600, AppColors.primaryDark),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating pill navigation with a separate add button.
class HomeDock extends StatelessWidget {
  const HomeDock({
    super.key,
    required this.index,
    required this.onChanged,
    this.onAdd,
  });
  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback? onAdd;

  static const _labels = [
    'Habits',
    'Benefits',
    'M/y',
    'Quick goals',
    'Settings',
  ];
  static const _icons = [
    Icons.check_circle_rounded,
    Icons.view_day_rounded,
    Icons.hub_outlined,
    Icons.checklist_rounded,
    Icons.settings_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Center(
              heightFactor: 1,
              child: Container(
                height: 54,
                constraints: const BoxConstraints(maxWidth: 340),
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xffeefcf9), Color(0xffd9f8ee)],
                  ),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: .16),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < _labels.length; i++)
                      Expanded(flex: i == index ? 2 : 1, child: _item(i)),
                  ],
                ),
              ),
            ),
          ),
          if (onAdd != null) const SizedBox(width: 8),
          if (onAdd != null)
            SizedBox.square(
              dimension: 50,
              child: onAdd == null
                  ? null
                  : FloatingActionButton(
                      tooltip: 'Add habit',
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: .8),
                        ),
                      ),
                      onPressed: onAdd,
                      child: const Icon(Icons.add_rounded, size: 26),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _item(int i) {
    final selected = i == index;
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? null : _labels[i],
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: double.infinity,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => onChanged(i),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Icon(
                      _icons[i],
                      size: 20,
                      color: selected ? Colors.white : AppColors.navIcon,
                    ),
                    if (selected) ...[
                      const SizedBox(width: 5),
                      Text(
                        _labels[i],
                        style: _inter(13, FontWeight.w600, Colors.white),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
