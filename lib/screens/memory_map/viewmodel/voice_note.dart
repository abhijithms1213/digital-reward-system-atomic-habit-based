import 'dart:async';
import 'dart:io';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../../../core/audio_policy.dart';

class VoiceNote {
  VoiceNote(this.fileName);
  String? fileName;
  AudioRecorder? _recorder;
  AudioPlayer? _player;
  bool recording = false;
  bool get playing =>
      _player?.playing == true &&
      _player?.processingState != ProcessingState.completed;

  Future<File> _file(String name) async =>
      File('${(await getApplicationSupportDirectory()).path}/$name');

  Future<void> start() async {
    final recorder = _recorder ??= AudioRecorder();
    if (!await recorder.hasPermission()) {
      throw const FileSystemException('Microphone permission required');
    }
    await discard();
    fileName = 'memory-${DateTime.now().microsecondsSinceEpoch}.m4a';
    try {
      await recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: (await _file(fileName!)).path,
      );
    } catch (_) {
      await discard();
      rethrow;
    }
    recording = true;
  }

  Future<void> stop() async {
    final path = await _recorder!.stop();
    recording = false;
    if (path == null || await File(path).length() == 0) {
      await discard();
      throw StateError('Empty recording');
    }
  }

  Future<void> toggle(void Function() refresh, void Function() failed) async {
    final player = _player ??= AudioPlayer();
    if (playing) return player.pause();
    if (player.processingState == ProcessingState.idle) {
      await player.setFilePath((await _file(fileName!)).path);
      if (AudioPolicy.muted) await player.setVolume(0);
    }
    if (player.processingState == ProcessingState.completed) {
      await player.seek(Duration.zero);
    }
    unawaited(player.play().then((_) => refresh(), onError: (_) => failed()));
  }

  Future<void> discard() async {
    await _player?.dispose();
    _player = null;
    final name = fileName;
    fileName = null;
    if (name != null) {
      final file = await _file(name);
      if (await file.exists()) await file.delete();
    }
  }

  Future<void> close({required bool keep}) async {
    if (recording) await _recorder?.cancel();
    await _recorder?.dispose();
    if (keep) {
      await _player?.dispose();
    } else {
      await discard();
    }
  }
}
