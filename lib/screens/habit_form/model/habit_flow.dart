const titles = [
  'What kind of habit?',
  'Name your habit',
  'How do you track it?',
  'Choose your reward',
  'Set a daily reminder',
  'Choose your plan',
  'Choose your habit',
  'What feels good about it?',
  'Set your daily timer',
  'Words of encouragement',
  'Habit stacking',
];
const taskTimes = <num>[0.5, 1, 2, 5, 10];
const phraseTimes = <num>[0.5, 1];

List<int> habitSteps({
  required bool editing,
  required bool guided,
  required String direction,
}) => editing
    ? [
        1,
        if (guided) ...[7, 8, 9],
        3,
        10,
        4,
      ]
    : [
        if (direction == 'build') 5,
        if (guided) ...[1, 7, 8, 9],
        if (!guided) 1,
        2,
        3,
        10,
        4,
      ];
