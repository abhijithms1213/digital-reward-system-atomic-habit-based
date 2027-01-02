import 'dart:io';
import 'dart:ui' show ImageFilter;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:drewardsystem/screens/challenge/model/rush_mode.dart';
import '../../zen/service/zen_service.dart';
import '../../zen/view/zen_mode.dart';
import '../model/challenge_session.dart';
import '../viewmodel/challenge_controller.dart';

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
    with SingleTickerProviderStateMixin {
  late final ChallengeController controller;
  @override
  void initState() {
    super.initState();
    controller = ChallengeController(
      ChallengeSession(
        name: widget.name,
        plan: widget.plan,
        day: widget.day,
        encouragement: widget.encouragement,
        restoredEnd: widget.restoredEnd,
        onDeadline: widget.onDeadline,
        zenPackages: widget.zenPackages,
        initialElapsed: widget.initialElapsed,
        initialPracticeStarted: widget.initialPracticeStarted,
        onProgress: widget.onProgress,
        musicPath: widget.musicPath,
        backgroundPath: widget.backgroundPath,
        taskMusicPath: widget.taskMusicPath,
        rush: RushMode.enabled.value,
      ),
    )..addListener(refresh);
  }

  void refresh() => setState(() {});
  @override
  void dispose() {
    controller.dispose();
    breath.dispose();
    super.dispose();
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
    await controller.restart();
  }

  @override
  Widget build(BuildContext context) {
    final before = controller.before;
    final finished = controller.finished;
    final running = controller.running;
    final elapsed = controller.elapsed;
    final practiceStarted = controller.practiceStarted;
    final phraseTime = controller.phraseTime;
    final started = running || elapsed > 0;
    final waitingForTask = controller.waitingForTask;
    final phrases = controller.session.phrases;
    final count = phrases.isEmpty ? 1 : phrases.length;
    final index = controller.session.phraseIndex(elapsed);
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

    final remaining = controller.remaining;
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
                          onTap: controller.toggle,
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
                            onTap: controller.toggleMute,
                            child: Icon(
                              controller.muted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                              color: _muted,
                              size: 20,
                              semanticLabel: controller.muted
                                  ? 'Unmute'
                                  : 'Mute',
                            ),
                          ),
                      ],
                    ),
                  ),
                if (waitingForTask && ZenService.supported)
                  ZenMode(packages: widget.zenPackages),
                if (waitingForTask)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 28),
                    child: FilledButton(
                      onPressed: controller.toggle,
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
                      onPressed: controller.toggle,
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
                          onPressed: controller.toggle,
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
                            tooltip: controller.muted ? 'Unmute' : 'Mute',
                            color: Colors.white,
                            icon: Icon(
                              controller.muted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                            ),
                            onPressed: controller.toggleMute,
                          )
                        else if (widget.taskMusicPath?.isNotEmpty == true)
                          IconButton(
                            onPressed: controller.toggleTaskMusic,
                            tooltip: controller.taskPaused
                                ? 'Play music'
                                : 'Pause music',
                            color: Colors.white,
                            icon: Icon(
                              controller.taskPaused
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
  const _Words(this.text, {this.size = 30, this.color = _ink, this.delay = 0});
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
