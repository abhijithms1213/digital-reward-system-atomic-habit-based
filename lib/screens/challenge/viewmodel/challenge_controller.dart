import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import '../../zen/service/zen_service.dart';
import 'package:drewardsystem/core/notifications/task_notifications.dart';
import '../model/challenge_session.dart';

class ChallengeController extends ChangeNotifier with WidgetsBindingObserver {
  final ChallengeSession session;
  bool _disposed = false;
  void _update(VoidCallback action) {
    if (_disposed) return;
    action();
    notifyListeners();
  }

  int get duration => session.duration;
  int get phraseTime => session.phraseTime;
  int get total => session.total;
  bool get running => timer?.isActive ?? false;
  bool get started => timer != null || elapsed > 0;
  bool get before => elapsed < phraseTime;
  bool get finished => elapsed >= total;
  bool get waitingForTask =>
      !session.encouragement && !before && !practiceStarted && !finished;
  int get remaining => (before ? phraseTime : total) - elapsed;
  final notifications = TaskNotifications();
  final music = AudioPlayer();
  bool muted = false;
  final taskMusic = AudioPlayer();
  DateTime? deadline;

  ChallengeController(this.session) {
    WidgetsBinding.instance.addObserver(this);
    if (session.zenPackages.isEmpty) ZenService.disable();
    elapsed = session.initialElapsed.clamp(0, total);
    practiceStarted = session.initialPracticeStarted;
    debugPrint(
      '[Challenge] ${session.name}: '
      'mode=${session.rush ? 'rush' : 'normal'}, '
      'type=${session.encouragement ? 'encouragement' : 'affirmation'}, '
      'phraseDuration=${phraseTime}s, taskDuration=${duration}s, '
      'showing=${session.phrases.length}/${session.encouragement ? 'encouragements' : 'affirmations'}',
    );
    final end = session.restoredEnd;
    if (end != null && !session.encouragement) {
      deadline = end;
      notifications.prepare();
      notifications.clear(force: true);
      practiceStarted = true;
      didChangeAppLifecycleState(AppLifecycleState.resumed);
    }
    if (session.encouragement) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed && !(timer?.isActive ?? false)) start();
      });
    }
    if (!session.encouragement &&
        session.initialPracticeStarted &&
        end == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed && !(timer?.isActive ?? false)) start();
      });
    }
  }

  Future<void>? _phraseAudioReady;

  Future<void> _loadPhraseAudio() async {
    final customPath = session.musicPath?.trim();
    if (customPath != null && customPath.isNotEmpty) {
      await music.setFilePath(customPath);
    } else {
      await music.setAsset(
        session.encouragement
            ? 'assets/audio/Encourage Yourself.mp3'
            : 'assets/audio/Positives_Habitio.mp3',
      );
    }
    await music.setLoopMode(LoopMode.one);
  }

  Future<void> _startMusic(Timer owner) async {
    try {
      await (_phraseAudioReady ??= _loadPhraseAudio());
      if (!owner.isActive || _disposed) return;
      await music.setVolume(muted ? 0 : (remaining / 5).clamp(0.0, 1.0));
      if (!owner.isActive || _disposed) return;
      await music.play();
    } catch (error) {
      if (owner.isActive) _phraseAudioReady = null;
      debugPrint('[Challenge] background music unavailable: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) notifications.clear();
    final end = deadline;
    if (end == null) return;
    if (state == AppLifecycleState.paused) {
      notifications.show(session.name, end);
    } else if (state == AppLifecycleState.resumed) {
      final left = (end.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil();
      timer?.cancel();
      _update(() {
        elapsed = total - left.clamp(0, duration);
        if (elapsed < total) {
          start();
        } else {
          taskMusic.stop();
          deadline = null;
          ZenService.deadline(null);
          ZenService.configure(const []);
          notifications.clear();
        }
      });
    }
  }

  int elapsed = 0;
  Timer? timer;
  bool practiceStarted = false;
  void start() {
    if (_disposed || running || finished) return;
    if (!session.encouragement && elapsed >= phraseTime) {
      if (!practiceStarted) notifications.prepare();
      practiceStarted = true;
      if (deadline == null) {
        deadline = DateTime.now().add(Duration(seconds: total - elapsed));
        session.onDeadline?.call(deadline);
        ZenService.configure(session.zenPackages);
      }
      notifications.schedule(session.name, deadline!);
      if (session.taskMusicPath?.isNotEmpty == true &&
          !taskPaused &&
          !taskMusic.playing) {
        unawaited(() async {
          try {
            if (taskMusic.processingState == ProcessingState.idle) {
              await taskMusic.setFilePath(session.taskMusicPath!);
              await taskMusic.setLoopMode(LoopMode.one);
            }
            if (_disposed || taskPaused || deadline == null) return;
            await taskMusic.play();
          } catch (error) {
            debugPrint('[Challenge] task music unavailable: $error');
          }
        }());
      }
      ZenService.deadline(deadline);
    }
    final offset = elapsed;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      _update(() => elapsed = offset + t.tick);
      final musicRemaining =
          (session.encouragement ? total : phraseTime) - elapsed;
      if (!muted && musicRemaining <= 5 && musicRemaining > 0) {
        music.setVolume(musicRemaining / 5);
      }
      session.onProgress?.call(elapsed, practiceStarted);
      if (!session.encouragement && !practiceStarted && elapsed >= phraseTime) {
        elapsed = phraseTime;
        music.stop();
        session.onProgress?.call(elapsed, false);
        t.cancel();
        return;
      }
      if (elapsed >= total) {
        t.cancel();
        taskMusic.stop();
        music.stop();
        deadline = null;
        if (practiceStarted) {
          ZenService.deadline(null);
          ZenService.configure(const []);
          if (WidgetsBinding.instance.lifecycleState ==
              AppLifecycleState.resumed) {
            notifications.clear();
          } else {
            notifications.finished(session.name);
          }
        }
      }
    });
    if (before) unawaited(_startMusic(timer!));
    notifyListeners();
  }

  Future<void> toggle() async {
    if (timer?.isActive ?? false) {
      timer!.cancel();
      if (!practiceStarted) {
        notifyListeners();
        if (music.playing) await music.pause();
        return;
      }
      if (taskMusic.playing) await taskMusic.pause();
      music.pause();
      if (practiceStarted) session.onDeadline?.call(null);
      if (practiceStarted) ZenService.deadline(null);
      if (practiceStarted) ZenService.configure(const []);
      deadline = null;
      notifications.clear();
    } else {
      start();
      return;
    }
    if (!_disposed) _update(() {});
  }

  void toggleMute() {
    muted = !muted;
    music.setVolume(muted ? 0 : (remaining / 5).clamp(0.0, 1.0));
    notifyListeners();
  }

  bool taskPaused = false;
  void toggleTaskMusic() {
    taskPaused = !taskPaused;
    if (taskPaused) {
      unawaited(taskMusic.pause());
    } else if (running) {
      unawaited(taskMusic.play());
    }
    notifyListeners();
  }

  Future<void> restart() async {
    timer?.cancel();
    timer = null;
    _phraseAudioReady = null;
    await music.stop();
    if (_disposed) return;
    taskMusic.stop();
    taskPaused = false;
    deadline = null;
    practiceStarted = false;
    notifications.clear();
    ZenService.deadline(null);
    ZenService.configure(const []);
    session.onDeadline?.call(null);
    session.onProgress?.call(0, false);
    _update(() => elapsed = 0);
    if (session.encouragement) start();
  }

  @override
  void dispose() {
    _disposed = true;
    session.onProgress?.call(elapsed, practiceStarted);
    WidgetsBinding.instance.removeObserver(this);
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.detached) {
      if (practiceStarted) ZenService.deadline(null);
      if (practiceStarted) ZenService.configure(const []);
      notifications.clear();
    }
    timer?.cancel();
    music.stop();
    music.dispose();
    taskMusic.dispose();
    super.dispose();
  }
}
