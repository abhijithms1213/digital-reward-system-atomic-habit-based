import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class ZenService {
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

  static ValueListenable<bool> get enabled => _enabled;
  static Future<void> update(String method) async {
    try {
      _enabled.value = await _channel.invokeMethod<bool>(method) ?? false;
    } on MissingPluginException {
      _enabled.value = false;
    }
  }
}
