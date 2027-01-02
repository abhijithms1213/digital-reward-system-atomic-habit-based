import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import '../service/zen_service.dart';

class ZenController {
  ZenController(this.onError) {
    if (ZenService.supported) {
      _listener = AppLifecycleListener(onResume: refresh);
      refresh();
    }
  }
  final VoidCallback onError;
  AppLifecycleListener? _listener;
  void dispose() => _listener?.dispose();
  Future<void> refresh() => _update('status');
  Future<void> setEnabled(bool enabled) =>
      _update(enabled ? 'enable' : 'disable');
  Future<void> _update(String method) async {
    try {
      await ZenService.update(method);
    } on PlatformException {
      onError();
    }
  }
}
