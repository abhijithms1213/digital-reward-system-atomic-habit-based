import 'dart:async';

import 'package:drewardsystem/core/audio_policy.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AudioPolicy.mutedForTesting = true;
  await testMain();
}
