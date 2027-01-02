import 'package:drewardsystem/screens/habit_form/model/habit_flow.dart';

void main() {
  for (final (editing, guided, direction, expected) in [
    (false, false, 'build', '5,1,2,3,10,4'),
    (false, true, 'build', '5,1,7,8,9,2,3,10,4'),
    (false, false, 'quit', '1,2,3,10,4'),
    (true, false, 'build', '1,3,10,4'),
    (true, true, 'build', '1,7,8,9,3,10,4'),
  ]) {
    final steps = habitSteps(
      editing: editing,
      guided: guided,
      direction: direction,
    );
    assert(steps.join(',') == expected);
  }
}
