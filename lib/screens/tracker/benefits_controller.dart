import 'package:get/get.dart';
import '../review/model/review_data.dart';
import '../review/model/review_points.dart';
import 'store.dart';

class BenefitsController extends GetxController {
  BenefitsController(this._store);

  final HabitStore _store;
  int? _simulation;

  BenefitsProgress get progress {
    final review = _store.habitIds
        .map((id) => _store.box.get(id))
        .where((row) => row?['mode'] == reviewMode)
        .firstOrNull;
    final days = Set<String>.from(review?['days'] ?? const []);
    final now = DateTime.now();
    return BenefitsProgress(
      streak: HabitStore.streak(days, now),
      checkIns: review == null ? null : reviewsToday(review),
      points: _simulation ?? reviewPoints(days, now),
      simulating: _simulation != null,
    );
  }

  void toggleSimulation(bool enabled) {
    _simulation = enabled ? progress.points : null;
    update();
  }

  void previewPoints(double value) {
    _simulation = value.round();
    update();
  }
}

class BenefitsProgress {
  const BenefitsProgress({
    required this.streak,
    required this.checkIns,
    required this.points,
    required this.simulating,
  });

  final int streak, points;
  final int? checkIns;
  final bool simulating;
  int get earned => points ~/ 3;
  int get left => 3 - points % 3;
  int get towardNext => points % 3;
  int threshold(int number) => number * 3;
  bool reached(int number) => number <= earned;
  bool upNext(int number) => number == earned + 1;
}
