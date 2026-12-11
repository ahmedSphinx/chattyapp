import 'package:flutter_test/flutter_test.dart';
import 'package:chattyapp/core/services/voice_recording_manager.dart';

void main() {
  // Initialize Flutter binding for tests that use platform channels
  TestWidgetsFlutterBinding.ensureInitialized();
  group('VoiceRecordingConfig', () {
    test('should have correct default values', () {
      const config = VoiceRecordingConfig();

      expect(config.maxDuration, equals(const Duration(minutes: 5)));
      expect(config.minDuration, equals(const Duration(seconds: 1)));
      expect(config.autoStopAtMaxDuration, isTrue);
      expect(config.enableAmplitude, isTrue);
    });

    test('should allow custom configuration', () {
      const config = VoiceRecordingConfig(
        maxDuration: Duration(minutes: 10),
        minDuration: Duration(seconds: 2),
        autoStopAtMaxDuration: false,
      );

      expect(config.maxDuration, equals(const Duration(minutes: 10)));
      expect(config.minDuration, equals(const Duration(seconds: 2)));
      expect(config.autoStopAtMaxDuration, isFalse);
    });
  });

  group('VoiceRecordingResult', () {
    test('should create valid result', () {
      final result = VoiceRecordingResult(
        filePath: '/path/to/audio.m4a',
        duration: const Duration(seconds: 30),
        fileSizeBytes: 50000,
        recordedAt: DateTime.now(),
      );

      expect(result.isValid, isTrue);
      expect(result.wasCancelled, isFalse);
      expect(result.errorMessage, isNull);
    });

    test('should create cancelled result', () {
      final result = VoiceRecordingResult.cancelled();

      expect(result.isValid, isFalse);
      expect(result.wasCancelled, isTrue);
      expect(result.filePath, isEmpty);
    });

    test('should create failed result', () {
      final result = VoiceRecordingResult.failed('Permission denied');

      expect(result.isValid, isFalse);
      expect(result.wasCancelled, isFalse);
      expect(result.errorMessage, equals('Permission denied'));
    });

    test('should be invalid when file size is zero', () {
      final result = VoiceRecordingResult(
        filePath: '/path/to/audio.m4a',
        duration: const Duration(seconds: 30),
        fileSizeBytes: 0,
        recordedAt: DateTime.now(),
      );

      expect(result.isValid, isFalse);
    });
  });

  group('VoiceRecordingManager', () {
    test('should format duration correctly', () {
      expect(
        VoiceRecordingManager.formatDuration(const Duration(seconds: 5)),
        equals('00:05'),
      );
      expect(
        VoiceRecordingManager.formatDuration(const Duration(minutes: 1, seconds: 30)),
        equals('01:30'),
      );
      expect(
        VoiceRecordingManager.formatDuration(const Duration(minutes: 5)),
        equals('05:00'),
      );
    });

    test('should start in idle state', () {
      final manager = VoiceRecordingManager();

      expect(manager.state, equals(RecordingState.idle));
      expect(manager.isIdle, isTrue);
      expect(manager.isRecording, isFalse);
      expect(manager.isPaused, isFalse);

      manager.dispose();
    });

    test('should report zero duration when idle', () {
      final manager = VoiceRecordingManager();

      expect(manager.currentDuration, equals(Duration.zero));

      manager.dispose();
    });
  });

  group('RecordingState', () {
    test('should have all expected states', () {
      expect(RecordingState.values.length, equals(8));
      expect(RecordingState.values, contains(RecordingState.idle));
      expect(RecordingState.values, contains(RecordingState.preparing));
      expect(RecordingState.values, contains(RecordingState.recording));
      expect(RecordingState.values, contains(RecordingState.paused));
      expect(RecordingState.values, contains(RecordingState.stopping));
      expect(RecordingState.values, contains(RecordingState.completed));
      expect(RecordingState.values, contains(RecordingState.failed));
      expect(RecordingState.values, contains(RecordingState.cancelled));
    });
  });
}
