import 'package:flutter/material.dart';
import 'package:get/get.dart' show GetBuilder;
import 'package:drewardsystem/screens/benefits/viewmodel/benefits_controller.dart';
import 'package:drewardsystem/screens/benefits/model/benefits_progress.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';

const _green = Color(0xff00794c);
const _mint = Color(0xff00b96b);
const _ink = Color(0xff13392d);
const _line = Color(0xffd5e6de);
const _rewards = [
  (Icons.palette_outlined, 'New theme'),
  (Icons.add_box_outlined, 'Extra habit slot'),
  (Icons.auto_awesome_outlined, 'New animation'),
];

class BenefitsPage extends StatelessWidget {
  const BenefitsPage({super.key, required this.store});
  final HabitStore store;
  @override
  Widget build(BuildContext context) => GetBuilder<BenefitsController>(
    global: false,
    init: BenefitsController(store),
    builder: (controller) {
      final progress = controller.progress;
      final points = progress.points;
      final streak = progress.streak;
      final earned = progress.earned;
      final left = progress.left;
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            itemCount: 31,
            itemBuilder: (context, i) {
              if (i > 0) return _Milestone(number: i, progress: progress);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Benefits',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        colors: [Color(0xffdef9e9), Color(0xfff4fbf7)],
                      ),
                      border: Border.all(color: _line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          !progress.simulating
                              ? 'Review your habits · $streak-day streak'
                              : 'Simulation · $points points',
                          style: const TextStyle(
                            color: _green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$points / 90 points',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: points / 90,
                          color: _mint,
                          backgroundColor: _line,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          earned == 30
                              ? 'All 30 milestones reached!'
                              : '$earned of 30 milestones · $left more ${left == 1 ? 'point' : 'points'} to the next',
                          style: const TextStyle(color: _ink),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    progress.checkIns == null
                        ? 'Create your first 90-day habit to start daily reviews.'
                        : 'Today · ${progress.checkIns}/2 reviews complete',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _green,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Complete both daily reviews to earn 1 point. Each missed day costs 1 point, down to zero. Every 3 points reveals a reward preview.',
                    style: TextStyle(height: 1.45),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Simulate points'),
                    value: progress.simulating,
                    onChanged: controller.toggleSimulation,
                  ),
                  if (progress.simulating) ...[
                    Slider(
                      value: points.toDouble(),
                      max: 90,
                      divisions: 90,
                      label: '$points points',
                      onChanged: controller.previewPoints,
                    ),
                    const Text('Preview only. Your check-ins stay unchanged.'),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Reward previews',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                  const Text(
                    'Unlocks are coming soon.',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 14),
                ],
              );
            },
          ),
        ),
      );
    },
  );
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
    final (icon, label) = _rewards[(number - 1) % _rewards.length];
    final accent = reached || next ? _mint : _line;
    return IntrinsicHeight(
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Column(
              children: [
                Expanded(child: Container(width: 3, color: accent)),
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: reached ? _green : Colors.white,
                    border: Border.all(color: accent, width: 2),
                    boxShadow: [
                      if (reached || next)
                        const BoxShadow(
                          color: Color(0x4400b96b),
                          blurRadius: 14,
                        ),
                    ],
                  ),
                  child: Text(
                    number.toString().padLeft(2, '0'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: reached ? Colors.white : _green,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 3,
                    color: number == 30
                        ? Colors.transparent
                        : reached
                        ? _mint
                        : _line,
                  ),
                ),
              ],
            ),
          ),
          Container(width: 14, height: 2, color: accent),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 9),
              padding: const EdgeInsets.all(16),
              decoration: ShapeDecoration(
                color: reached ? const Color(0xffe9fbf1) : Colors.white,
                shape: BeveledRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                  side: BorderSide(color: accent, width: 1.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: _green),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$day POINTS',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: _green,
                          ),
                        ),
                      ),
                      Icon(
                        reached
                            ? Icons.check_circle
                            : next
                            ? Icons.card_giftcard
                            : Icons.lock_outline,
                        size: 19,
                        color: reached || next ? _green : Colors.blueGrey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    reached
                        ? 'Milestone reached'
                        : next
                        ? 'Up next · ${progress.towardNext}/3 points'
                        : 'Locked · $day points',
                    style: const TextStyle(color: Color(0xff52695f)),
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
