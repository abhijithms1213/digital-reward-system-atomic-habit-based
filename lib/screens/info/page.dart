import 'package:flutter/material.dart';

class ScreenAbout extends StatelessWidget {
  const ScreenAbout({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Habit rewards',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const Text(
            'Choose a habit from the menu. When you finish it, tap Complete habit to play your reward.',
          ),
          const SizedBox(height: 24),
          Text('Mini tasks', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          const Text(
            'Pick a mini mode and break your habit into five steps. Tap once after each step. After the fifth reward, tap Reset tasks to start again. Switching modes clears your progress.',
          ),
        ],
      ),
    );
  }
}
