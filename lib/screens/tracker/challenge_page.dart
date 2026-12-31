import 'dart:async';
import 'package:flutter/material.dart';
import 'rush_mode.dart';

class ChallengePage extends StatefulWidget {
  const ChallengePage({
    super.key,
    required this.name,
    required this.plan,
    required this.day,
  });
  final String name;
  final Map plan;
  final int day;

  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage> {
  int get preparation => RushMode.enabled.value ? 30 : 120;
  int elapsed = 0;
  Timer? timer;
  int get duration =>
      RushMode.enabled.value ? 60 : (widget.plan['minutes'] as int) * 60;
  int get encouragementTime => RushMode.enabled.value ? 30 : 0;
  @override
  void initState() {
    super.initState();
    start();
  }

  void start() {
    final offset = elapsed;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => elapsed = offset + t.tick);
      if (elapsed >= preparation + duration) t.cancel();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final before = elapsed < preparation;
    final practiceFinished = elapsed >= preparation + duration;
    final finished =
        practiceFinished &&
        (!RushMode.enabled.value ||
            elapsed >= preparation + duration + encouragementTime);
    final encouragement = RushMode.enabled.value && practiceFinished;
    final remaining = before
        ? preparation - elapsed
        : encouragement
        ? preparation + duration + encouragementTime - elapsed
        : preparation + duration - elapsed;
    final phrases = (widget.plan['affirmations'] as List)
        .take(RushMode.enabled.value ? 3 : 5)
        .toList();
    final encouragements = (widget.plan['encouragements'] as List)
        .take(RushMode.enabled.value ? 3 : 5)
        .toList();
    final goal = widget.plan['goal'] as String;
    final running = timer!.isActive;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Day ${widget.day} of 90'),
        backgroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Text(
                  widget.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (goal.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(goal, textAlign: TextAlign.center),
                  ),
                const SizedBox(height: 32),
                if (!finished) ...[
                  Text(before ? 'Affirmations' : 'Practice time'),
                  const SizedBox(height: 20),
                  SizedBox.square(
                    dimension: 190,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CircularProgressIndicator(
                            value:
                                remaining /
                                (before
                                    ? preparation
                                    : encouragement
                                    ? encouragementTime
                                    : duration),
                            strokeWidth: 8,
                            backgroundColor: const Color(0xffe6f5ed),
                          ),
                        ),
                        Text(
                          '${(remaining ~/ 60).toString().padLeft(2, '0')}:${(remaining % 60).toString().padLeft(2, '0')}',
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    before
                        ? phrases[(elapsed * phrases.length ~/ preparation)
                              .clamp(0, phrases.length - 1)]
                        : encouragement
                        ? encouragements[((elapsed - preparation - duration) *
                                  encouragements.length ~/
                                  encouragementTime)
                              .clamp(0, encouragements.length - 1)]
                        : 'Take this time for ${widget.name}.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () => setState(() {
                      if (running) {
                        timer!.cancel();
                      } else {
                        start();
                      }
                    }),
                    child: Text(running ? 'Pause' : 'Resume'),
                  ),
                ] else ...[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 64,
                    color: Color(0xff00b96b),
                  ),
                  for (final phrase in widget.plan['encouragements'])
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        phrase,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Continue to reward'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
