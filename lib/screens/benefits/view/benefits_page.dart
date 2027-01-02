import 'package:drewardsystem/core/theme/colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' show GetBuilder;
import 'package:drewardsystem/screens/benefits/viewmodel/benefits_controller.dart';
import 'package:drewardsystem/screens/benefits/model/benefits_progress.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';

const _rewards = [
  (Icons.palette_rounded, 'New theme', Color(0xffa84dff)),
  (Icons.add_box_rounded, 'Extra habit slot', Color(0xff3b9ae8)),
  (Icons.auto_awesome_rounded, 'New animation', Color(0xfff77913)),
];
const _gold = Color(0xfff5b521);
const _line = Color(0xffdcefe8);

BoxDecoration _card({Color color = Colors.white, Color border = _line}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: border, width: 1.5),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryDark.withValues(alpha: .08),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    );

class BenefitsPage extends StatelessWidget {
  const BenefitsPage({super.key, required this.store});
  final HabitStore store;

  @override
  Widget build(BuildContext context) => GetBuilder<BenefitsController>(
    global: false,
    init: BenefitsController(store),
    builder: (controller) {
      final progress = controller.progress;
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            itemCount: 31,
            itemBuilder: (context, i) => i > 0
                ? _Milestone(number: i, progress: progress)
                : _header(controller),
          ),
        ),
      );
    },
  );

  Widget _header(BenefitsController controller) {
    final progress = controller.progress;
    final points = progress.points;
    final left = progress.left;
    final checkIns = progress.checkIns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Benefits',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        _hero(progress, points, left),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _card(),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  checkIns == null
                      ? 'Create your first 90-day habit to start daily reviews.'
                      : 'Today · $checkIns/2 reviews complete',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (checkIns != null)
                for (var i = 0; i < 2; i++)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Icon(
                      i < checkIns
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: AppColors.primary,
                      size: 30,
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Complete both daily reviews to earn 1 point. Each missed day costs 1 point, down to zero. Every 3 points reveals a reward preview.',
          style: TextStyle(height: 1.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: _card(),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  title: const Text('Simulate points'),
                  activeColor: AppColors.primary,
                  value: progress.simulating,
                  onChanged: controller.toggleSimulation,
                ),
                if (progress.simulating) ...[
                  Slider(
                    value: points.toDouble(),
                    max: 90,
                    divisions: 90,
                    label: '$points points',
                    activeColor: AppColors.primary,
                    inactiveColor: AppColors.mint,
                    onChanged: controller.previewPoints,
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: Text('Preview only. Your check-ins stay unchanged.'),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Reward previews',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const Text(
          'Unlocks are coming soon.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _hero(BenefitsProgress progress, int points, int left) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            !progress.simulating
                ? 'Review your habits · ${progress.streak}-day streak'
                : 'Simulation · $points points',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox.square(
            dimension: 132,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: points / 90,
                  strokeWidth: 12,
                  strokeCap: StrokeCap.round,
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                ),
                const Icon(Icons.emoji_events_rounded, size: 58, color: _gold),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '$points / 90 points',
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            progress.earned == 30
                ? 'All 30 milestones reached!'
                : '${progress.earned} of 30 milestones · $left more ${left == 1 ? 'point' : 'points'} to the next',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _Milestone extends StatelessWidget {
  const _Milestone({required this.number, required this.progress});
  final int number;
  final BenefitsProgress progress;

  @override
  Widget build(BuildContext context) {
    final day = progress.threshold(number);
    final reached = progress.reached(number);
    final next = progress.upNext(number);
    final (icon, label, accent) = _rewards[(number - 1) % _rewards.length];
    final active = reached || next;
    final path = reached ? AppColors.primary : AppColors.mint;
    return IntrinsicHeight(
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 4,
                    color: active ? AppColors.primary : AppColors.mint,
                  ),
                ),
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: reached ? AppColors.primary : Colors.white,
                    border: Border.all(
                      color: active ? AppColors.primary : AppColors.mint,
                      width: 3,
                    ),
                    boxShadow: [
                      if (next)
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: .45),
                          blurRadius: 16,
                        ),
                    ],
                  ),
                  child: reached
                      ? const Icon(Icons.check_rounded, color: Colors.white)
                      : Text(
                          number.toString().padLeft(2, '0'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                ),
                Expanded(
                  child: Container(
                    width: 4,
                    color: number == 30 ? Colors.transparent : path,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.all(14),
              decoration: _card(
                color: active
                    ? Color.alphaBlend(
                        accent.withValues(alpha: .10),
                        Colors.white,
                      )
                    : Colors.white,
                border: next ? accent : _line,
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: active ? .20 : .10),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      icon,
                      color: accent.withValues(alpha: active ? 1 : .55),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reached
                              ? 'Milestone reached'
                              : next
                              ? 'Up next · ${progress.towardNext}/3 points'
                              : 'Locked · $day points',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    reached
                        ? Icons.check_circle_rounded
                        : next
                        ? Icons.card_giftcard_rounded
                        : Icons.lock_outline_rounded,
                    color: active ? accent : AppColors.textSecondary,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
