import 'package:drewardsystem/core/constants/app_assets.dart';
import 'package:flutter/material.dart';

part 'widgets/sections.dart';
part 'widgets/cards.dart';
part 'widgets/typography.dart';

class ScreenAbout extends StatelessWidget {
  const ScreenAbout({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Theme.of(context).scaffoldBackgroundColor,
                Theme.of(
                  context,
                ).scaffoldBackgroundColor.withValues(alpha: 0.8),
              ],
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero Section
                      _HeroSection(),

                      const SizedBox(height: 32),

                      // Purpose Section
                      _FeatureCard(
                        icon: Icons.emoji_objects_outlined,
                        iconColor: Colors.amber,
                        title: 'What\'s the purpose of this app?',
                        children: const [
                          _HighlightText(
                            'Building habits that last is hard — especially daily routines.',
                          ),
                          SizedBox(height: 12),
                          _BodyText(
                            'You already know what to do, but staying consistent feels difficult. '
                            'Thats because most habits lack instant reward.',
                          ),
                          SizedBox(height: 16),
                          _SubheadingText(
                            'This app is built for people who struggle to:',
                          ),
                          SizedBox(height: 8),
                          _BulletPoint('Stay consistent with daily habits'),
                          _BulletPoint('Feel rewarded for their progress'),
                          _BulletPoint(
                            'Continue after 1–2 weeks without losing motivation',
                          ),
                          SizedBox(height: 16),
                          _HighlightBox(
                            text:
                                'This app gives you instant dopamine rewards for real progress — '
                                'using attractive animations and satisfying sound effects — '
                                'so your brain feels good immediately after doing the habit.',
                            color: Colors.purple,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Lazy Section
                      _FeatureCard(
                        icon: Icons.self_improvement_outlined,
                        iconColor: Colors.blue,
                        title: 'Feeling lazy or overwhelmed to start?',
                        children: const [
                          _BodyText('That\'s normal.'),
                          SizedBox(height: 12),
                          _SubheadingText('Big tasks feel heavy:'),
                          SizedBox(height: 8),
                          _IconBullet(icon: '🏋️', text: '1 hour workout'),
                          _IconBullet(icon: '📚', text: '1.5 hours studying'),
                          _IconBullet(icon: '📖', text: '1 hour reading'),
                          SizedBox(height: 16),
                          _HighlightText(
                            'That\'s why this app introduces Mini Tasks.',
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Mini Tasks System
                      _GradientCard(
                        gradient: LinearGradient(
                          colors: [
                            Colors.deepPurple.shade400,
                            Colors.purple.shade300,
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            _CardTitle(
                              icon: Icons.extension_outlined,
                              title: 'Mini Tasks System',
                              isWhite: true,
                            ),
                            SizedBox(height: 16),
                            _WhiteBullet(
                              'Each habit can be split into up to 5 tiny tasks',
                            ),
                            _WhiteBullet('Each tile represents one small step'),
                            _WhiteBullet('Each step gives its own reward'),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Workflow Section
                      _SectionDivider(title: 'Example Workflow'),

                      const SizedBox(height: 16),

                      _FeatureCard(
                        icon: Icons.loop_outlined,
                        iconColor: Colors.teal,
                        title: 'How Mini Tasks Reduce Friction',
                        children: const [
                          _BodyText(
                            'Sometimes the problem isn\'t the habit itself — it\'s starting.',
                          ),
                          SizedBox(height: 12),
                          _ItalicText(
                            'You want to study, but the book isn\'t even on the table.',
                          ),
                          _ItalicText(
                            'You want to work on a project, but opening the laptop feels heavy.',
                          ),
                          _ItalicText(
                            'You want to work out, but getting into position already feels tiring.',
                          ),
                          SizedBox(height: 16),
                          _HighlightBox(
                            text:
                                'Mini Tasks are designed to reduce friction to near zero by breaking '
                                'the habit into the smallest possible actions.',
                            color: Colors.teal,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Examples
                      const _ExampleCard(
                        emoji: '📚',
                        title: 'Studying',
                        subtitle: 'When You Can\'t Even Start',
                        steps: [
                          'Lightly clean the study table and sit on the chair',
                          'Take the book from your bag and place it at the center of the table',
                          'Open the book, take a pen and required materials',
                          'Read or write just 1–2 lines only',
                          'Continue naturally from there…',
                        ],
                        note:
                            'After completing each mini task, mark it in the app and claim your instant reward.',
                      ),

                      const SizedBox(height: 20),

                      const _ExampleCard(
                        emoji: '💻',
                        title: 'Working on a Project',
                        subtitle: 'Feeling Overwhelmed to Begin',
                        steps: [
                          'Sit on the chair',
                          'Open your laptop and Chrome / task tab',
                          'Open your notes or required files',
                          'Do the first tiny task only',
                          'Continue step by step…',
                        ],
                        note:
                            'You\'re not forcing productivity — you\'re entering the flow naturally.',
                      ),

                      const SizedBox(height: 20),

                      const _ExampleCard(
                        emoji: '🏋️',
                        title: 'Workout',
                        subtitle: 'Zero Motivation State',
                        steps: [
                          'Get into workout position',
                          'Do one single push-up',
                          'Rest and breathe',
                          'Do one more small movement',
                          'Continue if you feel like it…',
                        ],
                        note:
                            'Even one rep counts. Action creates motivation — not the other way around.',
                      ),

                      const SizedBox(height: 32),

                      // Time Splitting Tip
                      _TipCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            _TipHeader(),
                            SizedBox(height: 12),
                            _BodyText(
                              'You can also split tasks by time. For example, instead of a 1-hour session, '
                              'divide it into 5 × 12-minute mini sessions or any duration that feels easy to start.',
                            ),
                            SizedBox(height: 12),
                            _HighlightText(
                              'There is no fixed rule — split your habit based on your own logic and plan. '
                              'The goal is to reduce friction, start easily, and reward progress step by step.',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Science Section
                      _GradientCard(
                        gradient: LinearGradient(
                          colors: [
                            Colors.indigo.shade400,
                            Colors.blue.shade400,
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            _CardTitle(
                              icon: Icons.science_outlined,
                              title: 'Is this scientifically backed?',
                              isWhite: true,
                            ),
                            SizedBox(height: 16),
                            _WhiteText(
                              'Yes. This app is based on behavioral psychology, inspired mainly by concepts '
                              'from the book Atomic Habits.',
                            ),
                            SizedBox(height: 8),
                            _WhiteText(
                              'But implemented here in a unique, visual, and interactive way.',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
                // Footer
                SizedBox(
                  // color: Colors.amber,
                  height: 550,
                  width: double.infinity,
                  child: Stack(
                    // mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // LEFT SIDE – WHY I BUILT THIS APP
                      Positioned(
                        top: 10,
                        left: 16,
                        // right: 190,
                        child: Row(
                          children: [
                            Icon(
                              Icons.psychology,
                              color: Color(0xff033047),
                              size: 30,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Why I built this app',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xff033047),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 16,
                        right: 190, // leaves space for image
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 48),
                            Text(
                              'I built this app because I struggled to stay consistent '
                              'with good habits, even when I knew what to do.\n\n'
                              'Most habit apps only track progress, but they don’t make '
                              'progress feel rewarding. This app was created to solve that '
                              'problem by giving instant visual and sound-based rewards '
                              'for real effort.\n\n'
                              'contact: www.linkedin.com'
                              'github: www.github.com',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    height: 1.6,
                                    fontWeight: FontWeight.w500,
                                    fontStyle: FontStyle.italic,
                                  ),
                            ),
                          ],
                        ),
                      ),

                      Positioned(
                        // left: 0,
                        // top: 0,
                        bottom: 50,
                        right: -60,
                        child: Container(
                          decoration: BoxDecoration(
                            // color: Colors.red,
                            image: DecorationImage(
                              image: AssetImage(AppAssets.me),
                              fit: BoxFit.contain,
                            ),
                          ),
                          height: 450,
                          width: 280,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),
                _Footer(),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
