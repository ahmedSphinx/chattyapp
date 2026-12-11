import 'package:chattyapp/features/chat/presentation/widgets/audio_player_manager.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/services/app_logging_service.dart';
import '../../../../core/theme/app_colors.dart';

class AudioPlayerWidget extends StatefulWidget {
  final String audioUrl;
  final bool isMe;

  const AudioPlayerWidget({
    super.key,
    required this.audioUrl,
    required this.isMe,
  });

  @override
  State<AudioPlayerWidget> createState() => AudioPlayerWidgetState();
}

class AudioPlayerWidgetState extends State<AudioPlayerWidget> {
  late AudioPlayer _audioPlayer;
  final AudioPlayerManager _audioPlayerManager = AudioPlayerManager();
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _initAudioPlayer();
  }

  Future<void> _initAudioPlayer() async {
    try {
      await _audioPlayer.setUrl(widget.audioUrl);
    } catch (e) {
      AppLogging.logError('Error loading audio: $e');
      // Optionally, show an error message to the user
      if (mounted) {
        setState(() {
          // You might want to set an error state here
        });
      }
    }
    _audioPlayer.durationStream.listen((duration) {
      if (mounted) {
        setState(() {
          _duration = duration ?? Duration.zero;
        });
      }
    });
    _audioPlayer.positionStream.listen((position) {
      if (mounted) {
        setState(() {
          _position = position;
        });
      }
    });
    _audioPlayer.playerStateStream.listen((playerState) {
      if (mounted) {
        setState(() {
          _isPlaying = playerState.playing;
          if (playerState.processingState == ProcessingState.completed) {
            _position = Duration.zero;
            _isPlaying = false;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _audioPlayerManager.stop(_audioPlayer);
    _audioPlayer.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.8,
      //  padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: widget.isMe ? AppColor.sentMessage : AppColor.receivedMessage,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(
              _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
              color: widget.isMe ? AppColor.primary : AppColor.black,
            ),
            onPressed: () {
              if (_isPlaying) {
                _audioPlayerManager.pause(_audioPlayer);
              } else {
                _audioPlayerManager.play(_audioPlayer);
              }
            },
          ),
          Expanded(
            child: Column(
              children: [
                Slider(
                  min: 0.0,
                  max: _duration.inMilliseconds > 0 ? _duration.inMilliseconds.toDouble() : 1.0,
                  value: _position.inMilliseconds.toDouble().clamp(
                        0.0,
                        _duration.inMilliseconds > 0 ? _duration.inMilliseconds.toDouble() : 1.0,
                      ),
                  onChanged: (value) {
                    if (_duration.inMilliseconds > 0) {
                      _audioPlayer.seek(Duration(milliseconds: value.toInt()));
                    }
                  },
                  activeColor: widget.isMe ? AppColor.primary : AppColor.black,
                  inactiveColor: widget.isMe ? AppColor.white.withValues(alpha: 0.5) : AppColor.black.withValues(alpha: 0.5),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(_position),
                        style: TextStyle(
                          color: widget.isMe ? AppColor.primary : AppColor.black,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        _formatDuration(_duration),
                        style: TextStyle(
                          color: widget.isMe ? AppColor.primary : AppColor.black,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
