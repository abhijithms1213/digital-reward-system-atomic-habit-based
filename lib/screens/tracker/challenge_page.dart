import 'dart:async';
import 'package:flutter/material.dart';
import 'rush_mode.dart';

class ChallengePage extends StatefulWidget {
  const ChallengePage({
    super.key,
    required this.name,
    required this.plan,
    required this.day,
    this.encouragement = false,
  });
  final String name;
  final Map plan;
  final int day;
  final bool encouragement;

  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage> {
  int get preparation => RushMode.enabled.value ? 30 : 120;
  int elapsed = 0;
  Timer? timer;
  int get duration =>
      RushMode.enabled.value ? 60 : (widget.plan['minutes'] as int) * 60;
  int get phraseTime =>
      widget.encouragement ? (RushMode.enabled.value ? 30 : 120) : preparation;
  int get total => phraseTime + (widget.encouragement ? 0 : duration);

  ///
  @override
  void initState() {
    super.initState();
  }

  void start() {
    final offset = elapsed;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => elapsed = offset + t.tick);
      if (elapsed >= total) t.cancel();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final before = elapsed < phraseTime;
    final finished = elapsed >= total;
    final remaining = before ? phraseTime - elapsed : total - elapsed;
    final phrases =
        (widget.plan[widget.encouragement ? 'encouragements' : 'affirmations']
                as List)
            .take(RushMode.enabled.value ? 3 : 5)
            .toList();
    final goal = widget.plan['goal'] as String;
    final running = timer?.isActive ?? false;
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
                  Text(
                    widget.encouragement
                        ? 'Encouragement'
                        : before
                        ? 'Affirmations'
                        : 'Practice time',
                  ),
                  const SizedBox(height: 20),
                  SizedBox.square(
                    dimension: 190,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CircularProgressIndicator(
                            value: remaining / (before ? phraseTime : duration),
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
                        ? phrases[elapsed * phrases.length ~/ phraseTime]
                        : 'Take this time for ${widget.name}.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => setState(() {
                      if (running) {
                        timer!.cancel();
                      } else {
                        start();
                      }
                    }),
                    child: Text(running ? 'Pause' : 'Start'),
                  ),
                ] else ...[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 64,
                    color: Color(0xff00b96b),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () {
                      if (widget.encouragement) {
                        Navigator.pop(context);
                      } else {
                        Navigator.pop(context, true);
                      }
                    },
                    child: Text(
                      widget.encouragement ? 'Done' : 'Continue to reward',
                    ),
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
