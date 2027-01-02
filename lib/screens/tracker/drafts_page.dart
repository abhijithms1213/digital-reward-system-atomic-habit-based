import 'package:flutter/material.dart';

import 'package:drewardsystem/screens/habit_form/view/add_habit_page.dart';
import 'store.dart';

class DraftsPage extends StatefulWidget {
  const DraftsPage({super.key, required this.store});
  final HabitStore store;

  @override
  State<DraftsPage> createState() => _DraftsPageState();
}

class _DraftsPageState extends State<DraftsPage> {
  Future<void> resume(int id) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => AddHabitPage(store: widget.store, draftId: id),
      ),
    );
    if (result == 'challenge' && mounted) {
      Navigator.pop(context, result);
      return;
    }
    if (result == 'completed' && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draft completed and habit added')),
      );
      Navigator.pop(context, 'completed');
      return;
    }
    if (result == 'draft' && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Draft saved')));
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final drafts = widget.store.draftIds;
    return Scaffold(
      backgroundColor: const Color(0xfffbfcfb),
      appBar: AppBar(
        backgroundColor: const Color(0xfffbfcfb),
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Drafts',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: drafts.isEmpty
          ? const Center(child: Text('No saved drafts yet.'))
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: drafts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) {
                final id = drafts[index];
                final data = Map<String, dynamic>.from(
                  widget.store.box.get(id)!['draftData'] as Map,
                );
                final name = (data['name'] as String? ?? '').trim();
                final step = ((data['step'] as int?) ?? 0).clamp(0, 4);
                const steps = [
                  'Habit type',
                  'Name and style',
                  'Tracking goal',
                  'Reward animation',
                  'Daily reminder',
                ];
                return Card(
                  elevation: 0,
                  color: const Color(0xfff0f7f3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: Color(0xffcce5d7)),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    leading: const Icon(
                      Icons.edit_note_rounded,
                      color: Color(0xff318562),
                    ),
                    title: Text(
                      name.isEmpty ? 'Untitled habit' : name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Step ${(data['position'] ?? step) + 1} of ${data['total'] ?? 5} · ${data['stepLabel'] ?? steps[step]}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => resume(id),
                  ),
                );
              },
            ),
    );
  }
}
