import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

/// Recording state enum
enum RecordingState {
  idle,
  preparing,
  recording,
  paused,
  stopping,
  completed,
  failed,
  cancelled,
}

/// Recording result with metadata
class VoiceRecordingResult {
  final String filePath;
  final Duration duration;
  final int fileSizeBytes;
  final DateTime recordedAt;
  final String? errorMessage;
  final bool wasCancelled;

  VoiceRecordingResult({
    required this.filePath,
    required this.duration,
    required this.fileSizeBytes,
    required this.recordedAt,
    this.errorMessage,
    this.wasCancelled = false,
  });

  bool get isValid => errorMessage == null && !wasCancelled && fileSizeBytes > 0;

  factory VoiceRecordingResult.cancelled() {
    return VoiceRecordingResult(
      filePath: '',
      duration: Duration.zero,
      fileSizeBytes: 0,
      recordedAt: DateTime.now(),
      wasCancelled: true,
    );
  }

  factory VoiceRecordingResult.failed(String error) {
    return VoiceRecordingResult(
      filePath: '',
      duration: Duration.zero,
      fileSizeBytes: 0,
      recordedAt: DateTime.now(),
      errorMessage: error,
    );
  }
}

/// Configuration for voice recording
class VoiceRecordingConfig {
  /// Maximum recording duration (default: 5 minutes)
  final Duration maxDuration;

  /// Minimum recording duration to be valid (default: 1 second)
  final Duration minDuration;

  /// Audio encoder to use
  final AudioEncoder encoder;

  /// Bit rate for audio
  final int bitRate;

  /// Sample rate for audio
  final int sampleRate;

  /// Number of audio channels
  final int numChannels;

  /// Whether to show amplitude updates
  final bool enableAmplitude;

  /// Amplitude update interval
  final Duration amplitudeInterval;

  /// Auto-stop when max duration reached
  final bool autoStopAtMaxDuration;

  /// Warning threshold before max duration (e.g., 30 seconds before)
  final Duration maxDurationWarningThreshold;

  const VoiceRecordingConfig({
    this.maxDuration = const Duration(minutes: 5),
    this.minDuration = const Duration(seconds: 1),
    this.encoder = AudioEncoder.aacLc,
    this.bitRate = 128000,
    this.sampleRate = 44100,
    this.numChannels = 1,
    this.enableAmplitude = true,
    this.amplitudeInterval = const Duration(milliseconds: 100),
    this.autoStopAtMaxDuration = true,
    this.maxDurationWarningThreshold = const Duration(seconds: 30),
  });
}

/// Manages voice note recording with proper lifecycle handling
class VoiceRecordingManager {
  final AudioRecorder _recorder;
  final VoiceRecordingConfig config;
  final Uuid _uuid = const Uuid();

  // State
  RecordingState _state = RecordingState.idle;
  String? _currentFilePath;
  DateTime? _recordingStartTime;
  Duration _pausedDuration = Duration.zero;
  DateTime? _lastPauseTime;

  // Timers
  Timer? _durationTimer;
  Timer? _amplitudeTimer;
  Timer? _maxDurationTimer;

  // Streams
  final _stateController = StreamController<RecordingState>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _amplitudeController = StreamController<double>.broadcast();
  final _warningController = StreamController<String>.broadcast();

  // Getters
  RecordingState get state => _state;
  Stream<RecordingState> get stateStream => _stateController.stream;
  Stream<Duration> get durationStream => _durationController.stream;
  Stream<double> get amplitudeStream => _amplitudeController.stream;
  Stream<String> get warningStream => _warningController.stream;
  bool get isRecording => _state == RecordingState.recording;
  bool get isPaused => _state == RecordingState.paused;
  bool get isIdle => _state == RecordingState.idle;

  Duration get currentDuration {
    if (_recordingStartTime == null) return Duration.zero;
    if (_state == RecordingState.paused && _lastPauseTime != null) {
      return _lastPauseTime!.difference(_recordingStartTime!) - _pausedDuration;
    }
    return DateTime.now().difference(_recordingStartTime!) - _pausedDuration;
  }

  VoiceRecordingManager({
    AudioRecorder? recorder,
    this.config = const VoiceRecordingConfig(),
  }) : _recorder = recorder ?? AudioRecorder();

  /// Check if recording is available
  Future<bool> checkPermission() async {
    return await _recorder.hasPermission();
  }

  /// Start a new recording
  Future<bool> startRecording() async {
    if (_state != RecordingState.idle) {
      _warningController.add('Cannot start: recording already in progress');
      return false;
    }

    try {
      _setState(RecordingState.preparing);

      // Check permission
      if (!await _recorder.hasPermission()) {
        _setState(RecordingState.failed);
        _warningController.add('Microphone permission denied');
        return false;
      }

      // Generate unique file path
      final directory = await getTemporaryDirectory();
      final fileName = 'voice_${_uuid.v4()}.m4a';
      _currentFilePath = '${directory.path}/$fileName';

      // Configure and start recording
      await _recorder.start(
        RecordConfig(
          encoder: config.encoder,
          bitRate: config.bitRate,
          sampleRate: config.sampleRate,
          numChannels: config.numChannels,
        ),
        path: _currentFilePath!,
      );

      _recordingStartTime = DateTime.now();
      _pausedDuration = Duration.zero;
      _lastPauseTime = null;

      _setState(RecordingState.recording);
      _startTimers();

      return true;
    } catch (e) {
      _setState(RecordingState.failed);
      _warningController.add('Failed to start recording: $e');
      return false;
    }
  }

  /// Pause the current recording
  Future<bool> pauseRecording() async {
    if (_state != RecordingState.recording) {
      return false;
    }

    try {
      await _recorder.pause();
      _lastPauseTime = DateTime.now();
      _stopTimers();
      _setState(RecordingState.paused);
      return true;
    } catch (e) {
      _warningController.add('Failed to pause: $e');
      return false;
    }
  }

  /// Resume a paused recording
  Future<bool> resumeRecording() async {
    if (_state != RecordingState.paused) {
      return false;
    }

    try {
      await _recorder.resume();

      // Calculate paused duration
      if (_lastPauseTime != null) {
        _pausedDuration += DateTime.now().difference(_lastPauseTime!);
      }
      _lastPauseTime = null;

      _setState(RecordingState.recording);
      _startTimers();
      return true;
    } catch (e) {
      _warningController.add('Failed to resume: $e');
      return false;
    }
  }

  /// Stop recording and return the result
  Future<VoiceRecordingResult> stopRecording() async {
    if (_state != RecordingState.recording && _state != RecordingState.paused) {
      return VoiceRecordingResult.failed('No active recording');
    }

    try {
      _setState(RecordingState.stopping);
      _stopTimers();

      final path = await _recorder.stop();
      final duration = currentDuration;

      if (path == null || path.isEmpty) {
        _setState(RecordingState.failed);
        return VoiceRecordingResult.failed('Recording path is null');
      }

      // Check minimum duration
      if (duration < config.minDuration) {
        // Delete the file
        await _deleteFile(path);
        _setState(RecordingState.idle);
        return VoiceRecordingResult.failed(
          'Recording too short (minimum ${config.minDuration.inSeconds}s)',
        );
      }

      // Get file size
      final file = File(path);
      final fileSize = await file.exists() ? await file.length() : 0;

      _setState(RecordingState.completed);
      _reset();

      return VoiceRecordingResult(
        filePath: path,
        duration: duration,
        fileSizeBytes: fileSize,
        recordedAt: DateTime.now(),
      );
    } catch (e) {
      _setState(RecordingState.failed);
      _reset();
      return VoiceRecordingResult.failed('Failed to stop recording: $e');
    }
  }

  /// Cancel the current recording and delete the file
  Future<VoiceRecordingResult> cancelRecording() async {
    if (_state == RecordingState.idle) {
      return VoiceRecordingResult.cancelled();
    }

    try {
      _setState(RecordingState.cancelled);
      _stopTimers();

      final path = await _recorder.stop();

      // Delete the recorded file
      if (path != null && path.isNotEmpty) {
        await _deleteFile(path);
      }

      _reset();
      return VoiceRecordingResult.cancelled();
    } catch (e) {
      _reset();
      return VoiceRecordingResult.cancelled();
    }
  }

  /// Start duration and amplitude timers
  void _startTimers() {
    // Duration timer - update every 100ms
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final duration = currentDuration;
      _durationController.add(duration);

      // Check for max duration warning
      final remaining = config.maxDuration - duration;
      if (remaining <= config.maxDurationWarningThreshold && remaining > Duration.zero) {
        if (remaining.inSeconds == config.maxDurationWarningThreshold.inSeconds || remaining.inSeconds == 10 || remaining.inSeconds == 5) {
          _warningController.add('${remaining.inSeconds} seconds remaining');
        }
      }
    });

    // Max duration timer
    _maxDurationTimer?.cancel();
    if (config.autoStopAtMaxDuration) {
      final remaining = config.maxDuration - currentDuration;
      if (remaining > Duration.zero) {
        _maxDurationTimer = Timer(remaining, () async {
          _warningController.add('Maximum duration reached');
          await stopRecording();
        });
      }
    }

    // Amplitude timer
    if (config.enableAmplitude) {
      _amplitudeTimer?.cancel();
      _amplitudeTimer = Timer.periodic(config.amplitudeInterval, (_) async {
        try {
          final amplitude = await _recorder.getAmplitude();
          // Normalize amplitude to 0-1 range (dB is typically -160 to 0)
          final normalized = ((amplitude.current + 160) / 160).clamp(0.0, 1.0);
          _amplitudeController.add(normalized);
        } catch (e) {
          // Ignore amplitude errors
        }
      });
    }
  }

  /// Stop all timers
  void _stopTimers() {
    _durationTimer?.cancel();
    _durationTimer = null;
    _amplitudeTimer?.cancel();
    _amplitudeTimer = null;
    _maxDurationTimer?.cancel();
    _maxDurationTimer = null;
  }

  /// Reset state
  void _reset() {
    _currentFilePath = null;
    _recordingStartTime = null;
    _pausedDuration = Duration.zero;
    _lastPauseTime = null;
    _setState(RecordingState.idle);
  }

  /// Update state and notify listeners
  void _setState(RecordingState newState) {
    _state = newState;
    _stateController.add(newState);
  }

  /// Delete a file safely
  Future<void> _deleteFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      // Ignore deletion errors
    }
  }

  /// Format duration as MM:SS
  static String formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Dispose resources
  void dispose() {
    _stopTimers();
    _stateController.close();
    _durationController.close();
    _amplitudeController.close();
    _warningController.close();
    _recorder.dispose();
  }
}
