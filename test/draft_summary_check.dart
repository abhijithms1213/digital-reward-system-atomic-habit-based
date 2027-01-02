import 'package:drewardsystem/screens/drafts/model/draft_summary.dart';

void main() {
  final legacy = DraftSummary(1, {'step': 3});
  assert(legacy.name == 'Untitled habit' && legacy.label == 'Reward animation');
  assert(legacy.position == 4 && legacy.total == 5);
  final challenge = DraftSummary(2, {
    'name': ' Read ',
    'step': 10,
    'position': 7,
    'total': 9,
    'stepLabel': 'Habit stacking',
  });
  assert(challenge.name == 'Read' && challenge.label == 'Habit stacking');
  assert(challenge.position == 8 && challenge.total == 9);
}
