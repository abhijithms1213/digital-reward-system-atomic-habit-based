import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../../core/constants/app_assets.dart';
import 'controller.dart';
import 'model/habit_models.dart';
import '../tracker/page.dart';
import 'widgets/mini_tasks.dart';

class LottiePage extends GetView<LottieController> {
  const LottiePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;

    Future<void> openTracker({String? mode}) async {
      await Get.to(() => TrackerPage(mode: mode));
      if (!c.isClosed) await c.refreshProgress();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              top: 56,
              bottom: 124,
              child: Center(
                child: Obx(() {
                  if (c.loading.value) {
                    return Lottie.asset(
                      AppAssets.sandyLoadingLottie,
                      controller: c.loader,
                      width: 200,
                    );
                  }
                  final category = c.selected.value;
                  if (category.isMini) {
                    return WidgetMiniTasks(lottieFile: category.lottieResource);
                  }
                  final size = switch (category.modeName) {
                    'default' => 200.0,
                    'night' => 350.0,
                    'reading' => 330.0,
                    _ => 250.0,
                  };
                  return Lottie.asset(
                    category.lottieResource,
                    key: ValueKey(category),
                    controller: c.habit,
                    width: size,
                    height: size,
                    onLoaded: (composition) {
                      if (category == c.selected.value &&
                          category.modeName == 'default') {
                        c.habit.duration = composition.duration;
                      }
                    },
                  );
                }),
              ),
            ),
            Positioned.fill(
              child: Obx(() {
                if (!c.encouragementsVisible.value) {
                  return const SizedBox.shrink();
                }
                return Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(28, 110, 28, 40),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.favorite_rounded,
                        color: Color(0xff00b96b),
                        size: 54,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Keep going',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: Center(
                          child: Obx(() {
                            final words = c.challengeEncouragements
                                .take(3)
                                .toList();
                            if (words.isEmpty) return const SizedBox.shrink();
                            return AnimatedSwitcher(
                              duration: const Duration(milliseconds: 450),
                              child: Text(
                                words[c.encouragementIndex.value],
                                key: ValueKey(c.encouragementIndex.value),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            );
                          }),
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          onPressed: () =>
                              c.encouragementsVisible.value = false,
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            Positioned(
              bottom: -220,
              left: 0,
              right: 0,
              child: Lottie.asset(
                AppAssets.flextConfettiLottie,
                height: 700,
                controller: c.confetti,
                onLoaded: (composition) =>
                    c.confetti.duration = composition.duration,
              ),
            ),
            Positioned(
              bottom: -300,
              left: 0,
              right: 0,
              child: Lottie.asset(
                AppAssets.tapEffectLottie,
                height: 700,
                controller: c.ripple,
                onLoaded: (composition) =>
                    c.ripple.duration = composition.duration,
              ),
            ),
            Positioned.fill(
              child: Lottie.asset(
                AppAssets.confettiLottie,
                controller: c.celebration,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              child: Center(
                child: Lottie.asset(
                  AppAssets.pointEarnLottie,
                  controller: c.points,
                  width: 200,
                  height: 200,
                ),
              ),
            ),
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Center(
                child: Obx(() {
                  final mini = c.selected.value.isMini;
                  return Semantics(
                    button: true,
                    enabled: !(c.busy.value && mini),
                    label: !mini
                        ? 'Complete habit'
                        : c.step.value == 5
                        ? 'Reset tasks'
                        : 'Complete task ${c.step.value + 1}/5',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) {
                        if (c.busy.value && mini) return;
                        c.pressVisual(playSound: c.busy.value, mini: mini);
                      },
                      onTapCancel: () => c.pressed.value = false,
                      onTap: () {
                        if (!c.busy.value) c.reward();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 100),
                        width: 200,
                        height: 100,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: c.pressed.value
                              ? null
                              : const [
                                  BoxShadow(
                                    blurRadius: 30,
                                    offset: Offset(-28, -28),
                                    color: Colors.white,
                                  ),
                                  BoxShadow(
                                    blurRadius: 30,
                                    offset: Offset(28, 28),
                                    color: Colors.black45,
                                  ),
                                ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Obx(
                () => Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      width: 70,
                      height: 35,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .04),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: Colors.white),
                      ),
                      child: DropdownButton<Categories>(
                        value: c.selected.value,
                        isExpanded: true,
                        alignment: Alignment.center,
                        icon: const SizedBox.shrink(),
                        underline: const SizedBox.shrink(),
                        dropdownColor: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        menuMaxHeight: 300,
                        items: [
                          for (final category in c.categories)
                            DropdownMenuItem(
                              value: category,
                              child: Center(
                                child: Text(
                                  category.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: c.busy.value
                                        ? FontWeight.w400
                                        : FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                        ],
                        onChanged: c.busy.value ? null : c.select,
                      ),
                    ),
                    Tooltip(
                      message: 'About',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: c.busy.value
                            ? null
                            : () => Get.toNamed('/about'),
                        child: const Padding(
                          padding: EdgeInsets.fromLTRB(15, 6, 5, 14),
                          child: Icon(
                            Icons.chevron_left_sharp,
                            color: Color.fromARGB(83, 0, 0, 0),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 4,
              left: 8,
              child: Obx(
                () => IconButton(
                  tooltip: 'Back to habits',
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.black54,
                  ),
                  onPressed: c.busy.value ? null : () => Get.back<void>(),
                ),
              ),
            ),
            Positioned(
              top: 62,
              left: 16,
              child: Obx(() {
                final done = c.todayDone.value;
                final mini = c.selected.value.isMini;
                final progress = mini
                    ? '${done ? 5 : c.step.value}/5 steps'
                    : '${done ? 1 : 0}/1 completed';
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: done
                        ? const Color(0xffeaf8ef)
                        : const Color(0xfff5f5f5),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: done ? const Color(0xffb9e7c6) : Colors.black12,
                    ),
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => openTracker(mode: c.selected.value.modeName),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(scale: animation, child: child),
                          child: Icon(
                            done
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            key: ValueKey(done),
                            size: 20,
                            color: done
                                ? const Color(0xff2e9d50)
                                : Colors.black45,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${done ? 'Done' : 'Today'} · $progress',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: done
                                    ? const Color(0xff267d40)
                                    : Colors.black54,
                              ),
                            ),
                            ScaleTransition(
                              scale: Tween<double>(begin: 1, end: 1.18).animate(
                                CurvedAnimation(
                                  parent: c.streakPulse,
                                  curve: Curves.easeOutBack,
                                ),
                              ),
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${c.streak.value} day streak',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
            Positioned.fill(
              child: Obx(() {
                if (!c.encouragementsVisible.value) {
                  return const SizedBox.shrink();
                }
                return Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(28, 110, 28, 40),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.favorite_rounded,
                        color: Color(0xff00b96b),
                        size: 54,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Keep going',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final word in c.challengeEncouragements.take(
                              3,
                            ))
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Text(
                                  word,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          onPressed: () =>
                              c.encouragementsVisible.value = false,
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
