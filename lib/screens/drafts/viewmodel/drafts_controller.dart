import 'package:drewardsystem/core/storage/habit_store.dart';
import '../model/draft_summary.dart';

class DraftsController {
  const DraftsController(this.store);
  final HabitStore store;
  List<DraftSummary> get drafts => [
    for (final id in store.draftIds)
      DraftSummary(id, store.box.get(id)!['draftData'] as Map),
  ];
}
