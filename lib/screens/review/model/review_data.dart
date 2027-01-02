import 'package:drewardsystem/core/storage/habit_store.dart';

const reviewMode = 'daily-review';

int reviewsToday(Map row) =>
    (row['amounts']?[HabitStore.dayKey(DateTime.now())] as num?)?.toInt() ?? 0;
