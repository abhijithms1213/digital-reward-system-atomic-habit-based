import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/constants/app_assets.dart';
import '../../viewmodel/lottie_controller.dart';

class WidgetMiniTasks extends GetView<LottieController> {
  const WidgetMiniTasks({super.key, required this.lottieFile});
  final String lottieFile;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final tile in c.tiles.take(4))
                Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    color: Colors.black12,
                  ),
                  child: Lottie.asset(
                    lottieFile,
                    controller: tile,
                    width: 80,
                    height: 80,
                    onLoaded: (composition) {
                      tile.duration = lottieFile == AppAssets.success04Lottie
                          ? const Duration(milliseconds: 900)
                          : composition.duration;
                    },
                  ),
                ),
            ],
          ),
          Obx(
            () => c.step.value == c.tiles.length
                ? Lottie.asset(
                    lottieFile,
                    controller: c.tiles.last,
                    width: 200,
                    height: 200,
                  )
                : Lottie.asset(
                    AppAssets.arrowHitLottie,
                    controller: c.arrow,
                    width: 200,
                    height: 200,
                    onLoaded: (composition) =>
                        c.arrow.duration = composition.duration,
                  ),
          ),
        ],
      ),
    );
  }
}
