import 'package:flutter/material.dart';
import '../service/zen_service.dart';
import '../viewmodel/zen_controller.dart';

class ZenMode extends StatefulWidget {
  const ZenMode({super.key, this.packages = const []});
  final List<String> packages;
  @override
  State<ZenMode> createState() => _ZenModeState();
}

class _ZenModeState extends State<ZenMode> {
  late final ZenController controller;
  @override
  void initState() {
    super.initState();
    controller = ZenController(() {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update Zen mode.')),
        );
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> change(bool enabled) async {
    if (!enabled) return controller.setEnabled(false);
    if (widget.packages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add apps in this habit’s Zen settings first.'),
        ),
      );
      return;
    }
    final consent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enable Zen mode?'),
        content: const Text(
          'During task time, opening an app you selected for this habit sends you back to your phone’s Home screen. Pausing or ending the task lifts the restriction.\n\nAndroid Accessibility lets Zen mode detect when these apps open. It does not read screen content, save app activity or share data. Enable Zen mode in Accessibility settings if prompted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    if (consent == true && mounted) await controller.setEnabled(true);
  }

  @override
  Widget build(BuildContext context) => !ZenService.supported
      ? const SizedBox.shrink()
      : ValueListenableBuilder<bool>(
          valueListenable: ZenService.enabled,
          builder: (_, enabled, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Zen mode'),
              const SizedBox(width: 6),
              Switch(value: enabled, onChanged: change),
            ],
          ),
        );
}
