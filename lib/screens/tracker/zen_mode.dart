import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ZenMode extends StatefulWidget {
  const ZenMode({super.key, this.packages = const []});
  final List<String> packages;
  static const _channel = MethodChannel('habit/zen');
  static const _icons = MethodChannel('habit/zen/icons');
  static Future<Uint8List?> icon(String package) =>
      _icons.invokeMethod<Uint8List>('icon', package);
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static final _enabled = ValueNotifier(false);

  static Future<void> deadline(DateTime? end) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>(
        'deadline',
        end?.millisecondsSinceEpoch,
      );
    } on PlatformException catch (error) {
      debugPrint('Zen timer unavailable: $error');
    } on MissingPluginException {
      return;
    }
  }

  static Future<void> configure(List<String> packages) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('packages', packages);
    } on MissingPluginException {
      return;
    }
  }

  static Future<void> disable() async {
    _enabled.value = false;
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('disable');
    } on MissingPluginException {
      return;
    }
  }

  static Future<List<Map<String, String>>> installedApps() async {
    if (!supported) return const [];
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'installedApps',
      );
      return [
        for (final item in result ?? const [])
          if (item is Map)
            {'label': '${item['label']}', 'package': '${item['package']}'},
      ];
    } on PlatformException catch (error) {
      debugPrint('Could not load installed apps: $error');
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  State<ZenMode> createState() => _ZenModeState();
}

class _ZenModeState extends State<ZenMode> {
  AppLifecycleListener? listener;

  @override
  void initState() {
    super.initState();
    if (ZenMode.supported) {
      listener = AppLifecycleListener(onResume: refresh);
      refresh();
    }
  }

  @override
  void dispose() {
    listener?.dispose();
    super.dispose();
  }

  Future<void> refresh([String method = 'status']) async {
    try {
      ZenMode._enabled.value =
          await ZenMode._channel.invokeMethod<bool>(method) ?? false;
    } on MissingPluginException {
      ZenMode._enabled.value = false;
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update Zen mode.')),
        );
      }
    }
  }

  Future<void> change(bool enabled) async {
    if (!enabled) return refresh('disable');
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
          'During task time, opening Instagram or Facebook sends you back to your phone’s Home screen. Pausing or ending the task lifts the restriction.\n\nAndroid Accessibility lets Zen mode detect when these apps open, including their Lite versions. It does not read screen content, save app activity or share data. Enable Zen mode in Accessibility settings if prompted.',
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
    if (consent == true && mounted) await refresh('enable');
  }

  @override
  Widget build(BuildContext context) => !ZenMode.supported
      ? const SizedBox.shrink()
      : ValueListenableBuilder<bool>(
          valueListenable: ZenMode._enabled,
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
