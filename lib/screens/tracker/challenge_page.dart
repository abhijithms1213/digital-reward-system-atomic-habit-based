import 'dart:async';
import 'dart:io';
import 'dart:ui' show ImageFilter;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'rush_mode.dart';
import 'zen_mode.dart';
import 'task_notifications.dart';

const _ink = Color(0xff14332a);
const _muted = Color(0xff6b837b);
const _green = Color(0xff00a862);

// Soft sky for each phrase: mint, sky, lilac, peach, butter.
const _tints = [
  Color(0xffe3f6ec),
  Color(0xffe4f1fb),
  Color(0xffefeafb),
  Color(0xfffdeee6),
  Color(0xfffcf5dc),
];

class ChallengePage extends StatefulWidget {
  const ChallengePage({
    super.key,
    required this.name,
    required this.plan,
    required this.day,
    this.encouragement = false,
    this.restoredEnd,
    this.onDeadline,
    this.zenPackages = const [],
    this.initialElapsed = 0,
    this.initialPracticeStarted = false,
    this.onProgress,
    this.musicPath,
    this.backgroundPath,
    this.backgroundAffirmations = false,
    this.previewBackground = false,
    this.taskMusicPath,
  });
  final String name;
  final Map plan;
  final int day;
  final bool encouragement;
  final DateTime? restoredEnd;
  final ValueChanged<DateTime?>? onDeadline;
  final List<String> zenPackages;
  final int initialElapsed;
  final bool initialPracticeStarted;
  final void Function(int elapsed, bool practiceStarted)? onProgress;
  final String? musicPath;
  final String? backgroundPath;
  final bool backgroundAffirmations;
  final bool previewBackground;
  final String? taskMusicPath;

  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final notifications = TaskNotifications();
  final music = AudioPlayer();
  bool muted = false;
  final taskMusic = AudioPlayer();
  DateTime? deadline;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.zenPackages.isEmpty) ZenMode.disable();
    elapsed = widget.initialElapsed.clamp(0, total);
    practiceStarted = widget.initialPracticeStarted;
    debugPrint(
      '[Challenge] ${widget.name}: '
      'mode=${RushMode.enabled.value ? 'rush' : 'normal'}, '
      'type=${widget.encouragement ? 'encouragement' : 'affirmation'}, '
      'phraseDuration=${phraseTime}s, taskDuration=${duration}s, '
      'showing=${_phrases.length}/${widget.encouragement ? 'encouragements' : 'affirmations'}',
    );
    final end = widget.restoredEnd;
    if (end != null && !widget.encouragement) {
      deadline = end;
      notifications.prepare();
      notifications.clear(force: true);
      practiceStarted = true;
      didChangeAppLifecycleState(AppLifecycleState.resumed);
    }
    if (widget.encouragement) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !(timer?.isActive ?? false)) start();
      });
    }
    if (!widget.encouragement && widget.initialPracticeStarted && end == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !(timer?.isActive ?? false)) start();
      });
    }
  }

  Future<void> _startMusic() async {
    try {
      final customPath = widget.musicPath?.trim();
      if (customPath != null && customPath.isNotEmpty) {
        await music.setFilePath(customPath);
      } else {
        await music.setAsset(
          widget.encouragement
              ? 'assets/audio/Encourage Yourself.mp3'
              : 'assets/audio/Positives_Habitio.mp3',
        );
      }
      await music.setLoopMode(LoopMode.one);
      await music.setVolume(muted ? 0 : 1);
      await music.play();
    } catch (error) {
      debugPrint('[Challenge] background music unavailable: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) notifications.clear();
    final end = deadline;
    if (end == null) return;
    if (state == AppLifecycleState.paused) {
      notifications.show(widget.name, end);
    } else if (state == AppLifecycleState.resumed) {
      final left = (end.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil();
      timer?.cancel();
      setState(() {
        elapsed = total - left.clamp(0, duration);
        if (elapsed < total) {
          start();
        } else {
          deadline = null;
          ZenMode.deadline(null);
          ZenMode.configure(const []);
          notifications.clear();
        }
      });
    }
  }

  int elapsed = 0;
  Timer? timer;
  bool practiceStarted = false;
  int get duration => RushMode.enabled.value ? 60 : _seconds('minutes', 300);
  int get phraseTime => RushMode.enabled.value
      ? 30
      : _seconds(
          widget.encouragement ? 'encouragementMinutes' : 'cravingMinutes',
          60,
        );
  int get total => phraseTime + (widget.encouragement ? 0 : duration);

  int _seconds(String key, int fallback) {
    final minutes = num.tryParse('${widget.plan[key]}');
    if (minutes == null || !minutes.isFinite || minutes < .5) return fallback;
    return (minutes * 60).round();
  }

  List<String> get _phrases {
    final value =
        widget.plan[widget.encouragement ? 'encouragements' : 'affirmations'];
    if (value is! Iterable) return const [];
    // A 30-second phrase window cannot comfortably display all five entries.
    // Keep the same three-entry limit used by Rush mode for this short case.
    final limit = phraseTime <= 30 || RushMode.enabled.value ? 3 : 5;
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .take(limit)
        .toList();
  }

  /// Slow "breathing" glow behind the words.
  late final AnimationController breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat(reverse: true);

  /// Where lines appear. Shuffled each time the page opens.
  /// Kept at or below the middle so the upward rise stays on screen.
  late final List<Alignment> spots = [
    const Alignment(-1, 0),
    const Alignment(1, 0.3),
    const Alignment(0, 0.9),
    const Alignment(-1, 0.7),
    const Alignment(1, 0.8),
    const Alignment(0, 0.2),
  ]..shuffle();

  bool get _glassAffirmations =>
      !widget.encouragement &&
      widget.backgroundAffirmations &&
      widget.backgroundPath != null;

  Widget _moving({
    required Key key,
    required int spot,
    required bool running,
    required bool visible,
    required int ms,
    required String text,
  }) {
    return Align(
      key: key,
      alignment: spots[spot % spots.length],
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: _Rise(
          running: running,
          duration: Duration(milliseconds: ms),
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 1800),
            curve: Curves.easeInOut,
            child: _glassAffirmations
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x9914332a),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white54),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 238),
                            child: _Words(text, color: Colors.white, size: 25),
                          ),
                        ),
                      ),
                    ),
                  )
                : _Words(text),
          ),
        ),
      ),
    );
  }

  void start() {
    if (widget.encouragement || (!practiceStarted && elapsed < phraseTime)) {
      unawaited(_startMusic());
    }
    if (!widget.encouragement && elapsed >= phraseTime) {
      if (!practiceStarted) notifications.prepare();
      practiceStarted = true;
      if (deadline == null) {
        deadline = DateTime.now().add(Duration(seconds: total - elapsed));
        widget.onDeadline?.call(deadline);
        ZenMode.configure(widget.zenPackages);
      }
      notifications.schedule(widget.name, deadline!);
      if (widget.taskMusicPath?.isNotEmpty == true && !taskMusic.playing) {
        unawaited(() async {
          try {
            if (taskMusic.processingState == ProcessingState.idle) {
              await taskMusic.setFilePath(widget.taskMusicPath!);
              await taskMusic.setLoopMode(LoopMode.one);
            }
            await taskMusic.play();
          } catch (error) {
            debugPrint('[Challenge] task music unavailable: $error');
          }
        }());
      }
      ZenMode.deadline(deadline);
    }
    final offset = elapsed;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => elapsed = offset + t.tick);
      final musicRemaining =
          (widget.encouragement ? total : phraseTime) - elapsed;
      if (!muted && musicRemaining <= 5 && musicRemaining > 0) {
        music.setVolume(musicRemaining / 5);
      }
      widget.onProgress?.call(elapsed, practiceStarted);
      if (!widget.encouragement && !practiceStarted && elapsed >= phraseTime) {
        elapsed = phraseTime;
        music.stop();
        widget.onProgress?.call(elapsed, false);
        t.cancel();
        return;
      }
      if (elapsed >= total) {
        t.cancel();
        music.stop();
        deadline = null;
        if (practiceStarted) {
          ZenMode.deadline(null);
          ZenMode.configure(const []);
          if (WidgetsBinding.instance.lifecycleState ==
              AppLifecycleState.resumed) {
            notifications.clear();
          } else {
            notifications.finished(widget.name);
          }
        }
      }
    });
  }

  Future<void> toggle() async {
    if (timer?.isActive ?? false) {
      timer!.cancel();
      if (taskMusic.playing) await taskMusic.pause();
      music.pause();
      if (practiceStarted) widget.onDeadline?.call(null);
      if (practiceStarted) ZenMode.deadline(null);
      if (practiceStarted) ZenMode.configure(const []);
      deadline = null;
      notifications.clear();
    } else {
      start();
    }
    if (mounted) setState(() {});
  }

  Future<void> restartTimer() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Restart timer?'),
        content: const Text('Your current timer progress will be cleared.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Restart'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    timer?.cancel();
    await music.stop();
    deadline = null;
    practiceStarted = false;
    notifications.clear();
    ZenMode.deadline(null);
    ZenMode.configure(const []);
    widget.onDeadline?.call(null);
    widget.onProgress?.call(0, false);
    setState(() => elapsed = 0);
    if (widget.encouragement) start();
  }

  @override
  void dispose() {
    widget.onProgress?.call(elapsed, practiceStarted);
    WidgetsBinding.instance.removeObserver(this);
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.detached) {
      if (practiceStarted) ZenMode.deadline(null);
      if (practiceStarted) ZenMode.configure(const []);
      notifications.clear();
    }
    timer?.cancel();
    music.stop();
    music.dispose();
    taskMusic.dispose();
    breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final before = elapsed < phraseTime;
    final finished = elapsed >= total;
    final running = timer?.isActive ?? false;
    final started = running || elapsed > 0;
    final waitingForTask =
        !widget.encouragement && !before && !practiceStarted && !finished;
    final phrases = _phrases;

    final count = phrases.isEmpty ? 1 : phrases.length;
    final index = (elapsed * count ~/ phraseTime).clamp(0, count - 1);
    final slotEnd = ((index + 1) * phraseTime / count).ceil();
    // Fade out during the last 2 seconds of each phrase, but not while paused.
    final visible = !running || elapsed < slotEnd - 2;

    final Widget content;
    if (finished) {
      content = _centred('done', _done());
    } else if (!started) {
      content = _centred('intro', _intro());
    } else if (before) {
      content = _moving(
        key: ValueKey(index),
        spot: index,
        running: running,
        visible: visible,
        ms: phraseTime * 1000 ~/ count,
        text: phrases.isEmpty ? widget.name : phrases[index],
      );
    } else {
      content = const SizedBox.shrink();
    }

    final remaining = before ? phraseTime - elapsed : total - elapsed;
    if (before && started && _glassAffirmations) {
      return _imageTimer(
        FileImage(File(widget.backgroundPath!)),
        remaining,
        running,
        phrase: content,
      );
    }
    if (practiceStarted && !before && !finished && !widget.encouragement) {
      final path = widget.backgroundPath;
      final ImageProvider? image = path != null
          ? FileImage(File(path))
          : kDebugMode && Platform.isLinux && widget.previewBackground
          ? const AssetImage('assets/bg_test.jpg')
          : null;
      if (image != null) return _imageTimer(image, remaining, running);
    }

    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Day ${widget.day} of 90'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: _ink,
        elevation: 0,
      ),
      body: SizedBox.expand(
        child: AnimatedContainer(
          duration: const Duration(seconds: 3),
          decoration: BoxDecoration(
            image:
                before &&
                    widget.backgroundAffirmations &&
                    widget.backgroundPath != null
                ? DecorationImage(
                    image: FileImage(File(widget.backgroundPath!)),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: .28),
                      BlendMode.darken,
                    ),
                  )
                : null,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_tints[index % _tints.length], Colors.white],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ScaleTransition(
                        scale: Tween(begin: 0.8, end: 1.15).animate(
                          CurvedAnimation(
                            parent: breath,
                            curve: Curves.easeInOut,
                          ),
                        ),
                        child: Container(
                          width: 320,
                          height: 320,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [Colors.white, Color(0x00ffffff)],
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 500),
                            child: content,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (started && !finished && !waitingForTask)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _tile(
                          child: Text(
                            '${(remaining ~/ 60).toString().padLeft(2, '0')}:${(remaining % 60).toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 14,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        _tile(
                          onTap: toggle,
                          child: Icon(
                            running
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: _muted,
                            size: 20,
                            semanticLabel: running ? 'Pause' : 'Resume',
                          ),
                        ),
                        _tile(
                          onTap: restartTimer,
                          child: const Icon(
                            Icons.restart_alt_rounded,
                            color: _muted,
                            size: 20,
                            semanticLabel: 'Restart timer',
                          ),
                        ),
                        if (widget.encouragement ||
                            (!practiceStarted && elapsed < phraseTime))
                          _tile(
                            onTap: () {
                              setState(() => muted = !muted);
                              music.setVolume(muted ? 0 : 1);
                            },
                            child: Icon(
                              muted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                              color: _muted,
                              size: 20,
                              semanticLabel: muted ? 'Unmute' : 'Mute',
                            ),
                          ),
                      ],
                    ),
                  ),
                if (waitingForTask && ZenMode.supported)
                  ZenMode(packages: widget.zenPackages),
                if (waitingForTask)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 28),
                    child: FilledButton(
                      onPressed: toggle,
                      style: FilledButton.styleFrom(
                        backgroundColor: _ink,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(180, 56),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Start task'),
                    ),
                  )
                else if (!started && !finished)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 28),
                    child: FilledButton(
                      onPressed: toggle,
                      style: FilledButton.styleFrom(
                        backgroundColor: _ink,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(180, 56),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Begin'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imageTimer(
    ImageProvider image,
    int remaining,
    bool running, {
    Widget? phrase,
  }) {
    final time =
        '${(remaining ~/ 60).toString().padLeft(2, '0')}:${(remaining % 60).toString().padLeft(2, '0')}';
    return Scaffold(
      backgroundColor: _ink,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Day ${widget.day} of 90'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: image,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black38, Colors.transparent],
                stops: [0, .2],
              ),
            ),
          ),
          if (phrase != null)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 36, 20, 104),
                child: phrase,
              ),
            ),
          Positioned(
            bottom: MediaQuery.paddingOf(context).bottom,
            left: 0,
            right: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0x80305953),
                      border: Border.all(color: Colors.white38),
                      borderRadius: BorderRadius.circular(40),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    height: 52,
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Text(
                              time,
                              style: const TextStyle(
                                color: Colors.white,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: toggle,
                          tooltip: running ? 'Pause' : 'Resume',
                          color: Colors.white,
                          icon: Icon(
                            running
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                        if (phrase != null)
                          IconButton(
                            tooltip: muted ? 'Unmute' : 'Mute',
                            color: Colors.white,
                            icon: Icon(
                              muted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                            ),
                            onPressed: () {
                              setState(() => muted = !muted);
                              music.setVolume(
                                muted ? 0 : (remaining / 5).clamp(0.0, 1.0),
                              );
                            },
                          )
                        else if (widget.taskMusicPath?.isNotEmpty == true)
                          IconButton(
                            onPressed: () async {
                              if (taskMusic.playing) {
                                await taskMusic.pause();
                              } else {
                                await taskMusic.play();
                              }
                              if (mounted) setState(() => muted = !muted);
                            },
                            tooltip: muted ? 'Play music' : 'Pause music',
                            color: Colors.white,
                            icon: Icon(
                              muted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                            ),
                          ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: IconButton(
                              onPressed: restartTimer,
                              tooltip: 'Restart timer',
                              color: Colors.white,
                              icon: const Icon(Icons.restart_alt_rounded),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Small see-through tile that stays out of the way of the words.
  Widget _tile({required Widget child, VoidCallback? onTap}) {
    return Material(
      color: Colors.white.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(width: 64, height: 48, child: Center(child: child)),
      ),
    );
  }

  Widget _centred(String id, Widget child) {
    return Center(
      key: ValueKey(id),
      child: SingleChildScrollView(child: child),
    );
  }

  Widget _intro() {
    final goal = widget.plan['goal']?.toString().trim() ?? '';
    final prompt = goal.isNotEmpty ? goal : 'Encourage yourself';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Words(widget.name, size: 40),
        const SizedBox(height: 16),
        _Words(prompt, size: 19, color: _muted, delay: 700),
      ],
    );
  }

  Widget _done() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: const Icon(
            Icons.check_circle_rounded,
            size: 96,
            color: _green,
          ),
        ),
        const SizedBox(height: 24),
        _Words('Day ${widget.day} is yours.', delay: 300),
        if (widget.encouragement &&
            (widget.plan['goal']?.toString().trim().isNotEmpty ?? false)) ...[
          const SizedBox(height: 12),
          _Words(
            'Day ${widget.day} towards ${widget.plan['goal']}',
            size: 20,
            color: _muted,
            delay: 500,
          ),
        ],
        const SizedBox(height: 32),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, widget.encouragement ? null : true),
          style: FilledButton.styleFrom(
            backgroundColor: _ink,
            foregroundColor: Colors.white,
            minimumSize: const Size(200, 56),
          ),
          child: Text(widget.encouragement ? 'Done' : 'Continue to reward'),
        ),
      ],
    );
  }
}

/// Text that appears word by word.
class _Words extends StatelessWidget {
  const _Words(
    this.text, {
    super.key,
    this.size = 30,
    this.color = _ink,
    this.delay = 0,
  });
  final String text;
  final double size;
  final Color color;
  final int delay;

  @override
  Widget build(BuildContext context) {
    final words = text.split(' ');
    final ms = delay + 900 + words.length * 180;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ms),
      builder: (_, t, _) => Text.rich(
        TextSpan(
          children: [
            for (var i = 0; i < words.length; i++)
              TextSpan(
                text: '${words[i]} ',
                style: TextStyle(
                  color: color.withValues(
                    alpha: ((t * ms - delay - i * 180) / 900).clamp(0.0, 1.0),
                  ),
                ),
              ),
          ],
        ),
        textAlign: TextAlign.center,
        style: TextStyle(fontFamily: 'serif', fontSize: size, height: 1.45),
      ),
    );
  }
}

/// Moves its child straight up while it is on screen. Pauses with the timer.
class _Rise extends StatefulWidget {
  const _Rise({
    super.key,
    required this.running,
    required this.duration,
    required this.child,
  });
  final bool running;
  final Duration duration;
  final Widget child;

  static const distance = 100.0;

  @override
  State<_Rise> createState() => _RiseState();
}

class _RiseState extends State<_Rise> with SingleTickerProviderStateMixin {
  late final AnimationController move = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void initState() {
    super.initState();
    if (widget.running) move.forward();
  }

  @override
  void didUpdateWidget(_Rise old) {
    super.didUpdateWidget(old);
    if (widget.running == old.running) return;
    widget.running ? move.forward() : move.stop();
  }

  @override
  void dispose() {
    move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: move,
      child: widget.child,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -_Rise.distance * move.value),
        child: child,
      ),
    );
  }
}
