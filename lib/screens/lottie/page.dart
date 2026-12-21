import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../../core/constants/app_assets.dart';
import 'controller.dart';
import 'model/habit_models.dart';
import 'widgets/mini_tasks.dart';

class LottiePage extends GetView<LottieController> {
  const LottiePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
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
              bottom: 32,
              left: 0,
              right: 0,
              child: Center(
                child: Obx(() {
                  final mini = c.selected.value.isMini;
                  return ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      fixedSize: const Size(200, 88),
                      elevation: 12,
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: c.busy.value ? null : c.reward,
                    child: Text(
                      !mini
                          ? 'Complete habit'
                          : c.step.value == 5
                          ? 'Reset tasks'
                          : 'Complete task ${c.step.value + 1}/5',
                    ),
                  );
                }),
              ),
            ),
            Positioned(
              top: 4,
              right: 8,
              child: Obx(
                () => Row(
                  children: [
                    DropdownButton<Categories>(
                      value: c.selected.value,
                      menuMaxHeight: 300,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final category in c.categories)
                          DropdownMenuItem(
                            value: category,
                            child: Text(category.modeName),
                          ),
                      ],
                      onChanged: c.busy.value ? null : c.select,
                    ),
                    IconButton(
                      tooltip: 'About',
                      icon: const Icon(Icons.info_outline),
                      onPressed: c.busy.value
                          ? null
                          : () => Get.toNamed('/about'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
