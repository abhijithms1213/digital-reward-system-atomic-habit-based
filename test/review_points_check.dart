import 'package:drewardsystem/screens/review/model/review_points.dart';

void main() {
  final days = {'2027-01-01', '2027-01-02', '2027-01-03'};
  int score(int day) => reviewPoints(days, DateTime(2027, 1, day));
  assert(score(3) == 3);
  assert(score(4) == 3);
  assert(score(5) == 2);
  assert(score(6) == 1);
  assert(score(9) == 0);
  days.add('2027-01-05');
  assert(score(5) == 3);
  days.add('2027-01-15');
  assert(score(15) == 1);
}
