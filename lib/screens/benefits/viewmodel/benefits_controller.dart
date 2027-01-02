import 'package:get/get.dart';
import 'package:drewardsystem/screens/benefits/model/benefits_progress.dart';
import 'package:drewardsystem/screens/review/model/review_data.dart';
import 'package:drewardsystem/screens/review/model/review_points.dart';
import 'package:drewardsystem/core/storage/habit_store.dart';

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
