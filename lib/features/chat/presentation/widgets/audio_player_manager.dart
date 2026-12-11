import 'package:just_audio/just_audio.dart';

class AudioPlayerManager {
  static final AudioPlayerManager _instance = AudioPlayerManager._internal();
  factory AudioPlayerManager() => _instance;
  AudioPlayerManager._internal();

  AudioPlayer? _currentlyPlaying;

  Future<void> play(AudioPlayer player) async {
    if (_currentlyPlaying != null && _currentlyPlaying != player) {
      await _currentlyPlaying!.stop();
    }
    _currentlyPlaying = player;
    await player.play();
  }

  Future<void> stop(AudioPlayer player) async {
    if (_currentlyPlaying == player) {
      await player.stop();
      _currentlyPlaying = null;
    }
  }

  Future<void> pause(AudioPlayer player) async {
    if (_currentlyPlaying == player) {
      await player.pause();
    }
  }
}
