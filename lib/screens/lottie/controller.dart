import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/constants/app_assets.dart';
import 'model/habit_models.dart';

class LottieController extends GetxController with GetTickerProviderStateMixin {
  final categories = [
    Categories(modeName: 'default', lottieResource: AppAssets.trophyLottie),
    Categories(modeName: 'Dev', lottieResource: AppAssets.developerLottie),
    Categories(modeName: 'med', lottieResource: AppAssets.stressLottie),
    Categories(
      modeName: 'workout',
      lottieResource: AppAssets.gymWeightLiftLottie,
    ),
    Categories(modeName: 'reading', lottieResource: AppAssets.readingLottie),
    Categories(
      modeName: 'morning',
      lottieResource: AppAssets.coffeeMorningLottie,
    ),
    Categories(modeName: 'night', lottieResource: AppAssets.aimHitLottie),
    Categories(modeName: 'mini 01', lottieResource: AppAssets.success01Lottie),
    Categories(modeName: 'mini 02', lottieResource: AppAssets.success04Lottie),
    Categories(modeName: 'mini 03', lottieResource: AppAssets.success03Lottie),
  ];
  late final selected = categories.first.obs;
  final step = 0.obs;
  final busy = false.obs;
  final loading = false.obs;
  final _animations = <AnimationController>[];
  final _players = <String, AudioPlayer>{};

  AnimationController _animation(int milliseconds) {
    final animation = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: milliseconds),
    );
    _animations.add(animation);
    return animation;
  }

  late final habit = _animation(4000);
  late final celebration = _animation(4000);
  late final points = _animation(3000);
  late final ripple = _animation(1000);
  late final confetti = _animation(1000);
  late final loader = _animation(2000);
  late final arrow = _animation(1000);
  late final tiles = List.generate(5, (i) => _animation(i == 4 ? 2000 : 900));

  Future<void> _sound(String asset) async {
    if (isClosed) return;
    try {
      var player = _players[asset];
      if (player == null) {
        player = AudioPlayer();
        _players[asset] = player;
        await player.setAsset(asset);
        if (isClosed) return;
        if (asset == AppAssets.sfxEnterButton) {
          await player.setClip(
            start: const Duration(milliseconds: 1380),
            end: const Duration(seconds: 2),
          );
        } else if (asset == AppAssets.sfxUpVolumeRise) {
          await player.setClip(
            start: const Duration(milliseconds: 1300),
            end: const Duration(seconds: 4),
          );
          await player.setSpeed(2.4);
        } else if (asset == AppAssets.sfxMiniEnterForMiniTasks) {
          await player.setClip(start: const Duration(milliseconds: 50));
        }
        if (asset == AppAssets.sfxEnterButton || asset == AppAssets.sfxEarn) {
          await player.setVolume(.6);
        }
      }
      if (isClosed) return;
      await player.seek(Duration.zero);
      if (!isClosed) await player.play();
    } catch (error) {
      debugPrint('Unable to play $asset: $error');
    }
  }

  void _reset() {
    for (final animation in _animations) {
      animation.reset();
    }
    step.value = 0;
  }

  Future<void> select(Categories? category) async {
    if (isClosed ||
        busy.value ||
        category == null ||
        selected.value == category) {
      return;
    }
    busy.value = true;
    loading.value = true;
    _reset();
    selected.value = category;
    habit.duration = Duration(seconds: category.modeName == 'reading' ? 5 : 4);
    try {
      await loader.forward(from: .4).orCancel;
    } on TickerCanceled {
      // The route was closed.
    } finally {
      if (!isClosed) {
        loading.value = false;
        busy.value = false;
      }
    }
  }

  Future<void> reward() async {
    if (isClosed || busy.value) return;
    busy.value = true;
    try {
      final mini = selected.value.isMini;
      confetti.forward(from: 0);
      unawaited(
        _sound(
          mini ? AppAssets.sfxMiniEnterForMiniTasks : AppAssets.sfxEnterButton,
        ),
      );
      if (mini) {
        if (step.value == tiles.length) {
          _reset();
          return;
        }
        final tile = tiles[step.value++];
        tile.animateTo(.8);
        if (step.value == tiles.length) {
          celebration.forward(from: 0);
        } else {
          arrow.forward(from: 0);
        }
        await Future<void>.delayed(const Duration(milliseconds: 800));
        if (!isClosed) unawaited(_sound(AppAssets.sfxMiniEarnSound));
        return;
      }

      ripple.forward(from: 0);
      unawaited(_sound(AppAssets.sfxUpVolumeRise));
      await Future<void>.delayed(const Duration(milliseconds: 950));
      if (isClosed) return;
      habit.forward(from: 0);
      celebration.forward(from: 0);
      unawaited(_sound(AppAssets.sfxEarn));
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (isClosed) return;
      points.forward(from: 0);
      await Future<void>.delayed(const Duration(milliseconds: 4500));
      if (!isClosed) _reset();
    } finally {
      if (!isClosed) busy.value = false;
    }
  }

  @override
  void onClose() {
    for (final animation in _animations) {
      animation.dispose();
    }
    for (final player in _players.values) {
      unawaited(player.dispose());
    }
    super.onClose();
  }
}
