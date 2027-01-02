import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/audio_policy.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';
import '../model/habit_models.dart';

class LottieController extends GetxController with GetTickerProviderStateMixin {
  static const miniEarnSoundDelay = Duration(milliseconds: 800);
  final categories = <Categories>[...Categories.defaults].obs;
  late final selected = categories.first.obs;
  final step = 0.obs;
  final pressed = false.obs;
  Timer? _release;
  final busy = false.obs;
  final loading = false.obs;
  final todayDone = false.obs;
  final streak = 0.obs;
  final completedChallenge = Rxn<Map>();
  int challengeDay = 1;
  final _animations = <AnimationController>[];
  final _players = <String, AudioPlayer>{};
  final _playerLoads = <String, Future<AudioPlayer>>{};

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
  late final streakPulse = _animation(500);
  late final ripple = _animation(1000);
  late final confetti = _animation(1000);
  late final loader = _animation(2000);
  late final arrow = _animation(1000);
  late final tiles = List.generate(5, (i) => _animation(i == 4 ? 2000 : 900));

  bool get canPress => !busy.value || !selected.value.isMini;

  String get actionLabel {
    if (!selected.value.isMini) return 'Complete habit';
    if (step.value == tiles.length) return 'Reset tasks';
    return 'Complete task ${step.value + 1}/${tiles.length}';
  }

  String get progressLabel {
    final done = todayDone.value;
    if (!selected.value.isMini) return '${done ? 1 : 0}/1 completed';
    return '${done ? tiles.length : step.value}/${tiles.length} steps';
  }

  void beginPress() {
    if (canPress) {
      pressVisual(playSound: busy.value, mini: selected.value.isMini);
    }
  }

  void cancelPress() => pressed.value = false;

  void configureDuration(Categories category, Duration duration) {
    if (category == selected.value && category.modeName == 'default') {
      habit.duration = duration;
    }
  }

  void pressVisual({bool playSound = false, bool mini = false}) {
    pressed.value = true;
    _release?.cancel();
    _release = Timer(
      const Duration(milliseconds: 220),
      () => pressed.value = false,
    );
    if (playSound) {
      unawaited(
        _sound(
          mini ? AppAssets.sfxMiniEnterForMiniTasks : AppAssets.sfxEnterButton,
        ),
      );
    }
  }

  @override
  void onInit() {
    super.onInit();
    final initial = Get.arguments;
    final initialCategory = initial is Categories
        ? initial
        : initial is Map && initial['category'] is Categories
        ? initial['category'] as Categories
        : null;
    if (initialCategory != null) {
      final category = categories.firstWhere(
        (item) => item.modeName == initialCategory.modeName,
        orElse: () {
          categories.add(initialCategory);
          return initialCategory;
        },
      );
      selected.value = category;
      habit.duration = Duration(
        seconds: category.modeName == 'reading' ? 5 : 4,
      );
    }
    unawaited(_loadCustomCategories());
    unawaited(_prepareMiniSounds());
    unawaited(refreshProgress());
  }

  Future<void> _loadCustomCategories() async {
    try {
      final store = await HabitStore.open();
      for (final category in store.customCategories()) {
        if (!categories.any((item) => item.modeName == category.modeName)) {
          categories.add(category);
        }
      }
    } catch (error) {
      debugPrint('Could not load custom habits: $error');
    }
  }

  Future<void> reloadCustomCategories() async {
    try {
      final store = await HabitStore.open();
      final custom = store.customCategories();
      categories.removeWhere((item) => item.modeName.startsWith('custom:'));
      categories.addAll(custom);
      for (final category in custom) {
        if (selected.value.modeName == category.modeName) {
          selected.value = category;
        }
      }
    } catch (error) {
      debugPrint('Could not refresh custom habits: $error');
    }
  }

  Future<void> refreshProgress() async {
    try {
      final store = await HabitStore.open();
      if (isClosed) return;
      todayDone.value = store.isDoneToday(selected.value.modeName);
      streak.value = store.streakForMode(selected.value.modeName);
    } catch (error) {
      debugPrint('Could not load habit progress: $error');
    }
  }

  Future<void> _sound(String asset) async {
    if (isClosed || AudioPolicy.muted) return;
    try {
      final player = await _soundPlayer(asset);
      if (isClosed) return;
      await player.seek(Duration.zero);
      if (!isClosed) await player.play();
    } catch (error) {
      debugPrint('Unable to play $asset: $error');
    }
  }

  Future<void> _prepareMiniSounds() async {
    if (AudioPolicy.muted) return;
    try {
      await Future.wait([
        _soundPlayer(AppAssets.sfxMiniEnterForMiniTasks),
        _soundPlayer(AppAssets.sfxMiniEarnSound),
      ]);
    } catch (error) {
      debugPrint('Unable to preload mini-task sounds: $error');
    }
  }

  Future<void> _playMiniEarnSoundAfterDelay() async {
    if (AudioPolicy.muted) return;
    await Future<void>.delayed(miniEarnSoundDelay);
    if (!isClosed) unawaited(_sound(AppAssets.sfxMiniEarnSound));
  }

  Future<AudioPlayer> _soundPlayer(String asset) async {
    final loaded = _playerLoads[asset];
    if (loaded != null) return loaded;
    final loading = () async {
      final player = AudioPlayer();
      _players[asset] = player;
      await player.setAsset(asset);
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
      return player;
    }();
    _playerLoads[asset] = loading;
    return loading;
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
    unawaited(refreshProgress());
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

  Future<void> _recordCompletion(String mode, DateTime day) async {
    try {
      final previousStreak = streak.value;
      final store = await HabitStore.open();
      await store.completeMode(mode, day);
      await refreshProgress();
      final row = store.box.values.firstWhere((row) => row['mode'] == mode);
      if (!isClosed && row['challenge'] is Map) {
        challengeDay = (row['days'] as List).length.clamp(1, 90);
        completedChallenge.value = row['challenge'];
      }
      if (!isClosed && streak.value > previousStreak) {
        streakPulse.forward(from: 0);
      }
    } catch (error) {
      debugPrint('Could not save $mode: $error');
      if (!isClosed && Get.context != null) {
        Get.snackbar(
          'Check-in not saved',
          'Please try again or check the habit in your tracker.',
        );
      }
    }
  }

  Future<void> reward() async {
    if (isClosed || busy.value) return;
    busy.value = true;
    final category = selected.value;
    final completesHabit = !category.isMini || step.value == tiles.length - 1;
    try {
      pressVisual();
      final mini = category.isMini;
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
        unawaited(_playMiniEarnSoundAfterDelay());
        if (step.value == tiles.length) {
          await celebration.forward(from: 0).orCancel;
        } else {
          await arrow.forward(from: 0).orCancel;
        }
        if (completesHabit && !isClosed) {
          await _recordCompletion(category.modeName, DateTime.now());
        }
        return;
      }

      ripple.forward(from: 0);
      unawaited(_sound(AppAssets.sfxUpVolumeRise));
      await Future<void>.delayed(const Duration(milliseconds: 950));
      if (isClosed) return;
      final habitAnimation = habit.forward(from: 0).orCancel;
      final celebrationAnimation = celebration.forward(from: 0).orCancel;
      unawaited(_sound(AppAssets.sfxEarn));
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (isClosed) return;
      final pointsAnimation = points.forward(from: 0).orCancel;
      await Future.wait([
        habitAnimation,
        celebrationAnimation,
        pointsAnimation,
      ]);
      if (!isClosed) {
        _reset();
        if (completesHabit) {
          await _recordCompletion(category.modeName, DateTime.now());
        }
      }
    } finally {
      if (!isClosed) busy.value = false;
    }
  }

  @override
  void onClose() {
    _release?.cancel();
    for (final animation in _animations) {
      animation.dispose();
    }
    for (final player in _players.values) {
      unawaited(player.dispose());
    }
    super.onClose();
  }
}
