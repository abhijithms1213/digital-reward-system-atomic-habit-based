import 'package:just_audio/just_audio.dart';

class MusicPreviewController {
  MusicPreviewController(String path) {
    loaded = _player.setFilePath(path);
  }

  final _player = AudioPlayer();
  late final Future<Duration?> loaded;
  bool _disposed = false;

  Stream<bool> get playing => _player.playerStateStream
      .map(
        (state) =>
            state.playing && state.processingState != ProcessingState.completed,
      )
      .distinct();

  Future<void> toggle() async {
    if (_disposed) return;
    if (_player.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero);
    } else if (_player.playing) {
      return _player.pause();
    }
    if (!_disposed) await _player.play();
  }

  Future<void> dispose() {
    _disposed = true;
    return _player.dispose();
  }
}
