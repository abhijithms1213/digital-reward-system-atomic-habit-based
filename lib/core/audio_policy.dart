import 'package:flutter/foundation.dart';

/// Keep local Linux development and automated tests silent.
class AudioPolicy {
  static bool mutedForTesting = false;

  static bool get muted =>
      mutedForTesting ||
      (!kIsWeb && kDebugMode && defaultTargetPlatform == TargetPlatform.linux);
}
