import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

import 'app_logging_service.dart';

class MediaLimits {
  final int maxSize;
  final int? maxDuration;
  final List<String> formats;

  const MediaLimits({
    required this.maxSize,
    this.maxDuration,
    required this.formats,
  });
}

class ProcessedMedia {
  final File file;
  final File? thumbnail;
  final int? duration;
  final String? error;

  ProcessedMedia({
    required this.file,
    this.thumbnail,
    this.duration,
    this.error,
  });
}

class UploadSession {
  final String sessionId;
  final String statusId;
  final File mediaFile;
  final String remotePath;
  final UploadTask? uploadTask;
  final DateTime createdAt;
  double progress;
  String? downloadUrl;
  String? error;

  UploadSession({
    required this.sessionId,
    required this.statusId,
    required this.mediaFile,
    required this.remotePath,
    this.uploadTask,
    required this.createdAt,
    this.progress = 0.0,
    this.downloadUrl,
    this.error,
  });
}

class StatusMediaService {
  final FirebaseStorage _storage;
  final Map<String, UploadSession> _activeSessions = {};

  static const Map<String, MediaLimits> MEDIA_LIMITS = {
    'image': MediaLimits(
      maxSize: 16 * 1024 * 1024, // 16MB
      formats: ['jpg', 'jpeg', 'png', 'gif', 'webp'],
    ),
    'video': MediaLimits(
      maxSize: 100 * 1024 * 1024, // 100MB
      maxDuration: 30, // 30 seconds
      formats: ['mp4', 'mov', 'avi'],
    ),
    'audio': MediaLimits(
      maxSize: 16 * 1024 * 1024, // 16MB
      maxDuration: 30, // 30 seconds
      formats: ['m4a', 'aac', 'mp3'],
    ),
  };

  StatusMediaService(this._storage);

  /// Process and validate media file before upload
  Future<ProcessedMedia> processMedia(File file, String mediaType) async {
    try {
      final limits = MEDIA_LIMITS[mediaType];
      if (limits == null) {
        return ProcessedMedia(
          file: file,
          error: 'Unsupported media type: $mediaType',
        );
      }

      // Validate file size
      final fileSize = await file.length();
      if (fileSize > limits.maxSize) {
        return ProcessedMedia(
          file: file,
          error: 'File too large. Max size: ${_formatBytes(limits.maxSize)}',
        );
      }

      // Validate file format
      final extension = path.extension(file.path).toLowerCase().substring(1);
      if (!limits.formats.contains(extension)) {
        return ProcessedMedia(
          file: file,
          error: 'Unsupported format. Supported: ${limits.formats.join(', ')}',
        );
      }

      switch (mediaType) {
        case 'image':
          return await _processImage(file);
        case 'video':
          return await _processVideo(file, limits.maxDuration!);
        case 'audio':
          return await _processAudio(file, limits.maxDuration!);
        default:
          return ProcessedMedia(file: file, error: 'Unknown media type');
      }
    } catch (e) {
      return ProcessedMedia(file: file, error: 'Processing failed: $e');
    }
  }

  /// Start resumable upload with progress tracking
  Future<String> startResumableUpload({
    required String statusId,
    required File mediaFile,
    required String userId,
    Function(double)? onProgress,
  }) async {
    try {
      final sessionId = '${statusId}_${DateTime.now().millisecondsSinceEpoch}';
      final fileName = path.basename(mediaFile.path);
      final remotePath = 'status_media/$userId/$statusId/$fileName';

      // Create upload task with resumable upload
      final ref = _storage.ref().child(remotePath);
      final uploadTask = ref.putFile(
        mediaFile,
        SettableMetadata(
          customMetadata: {
            'statusId': statusId,
            'sessionId': sessionId,
            'userId': userId,
            'originalSize': mediaFile.lengthSync().toString(),
          },
        ),
      );

      // Create upload session
      final session = UploadSession(
        sessionId: sessionId,
        statusId: statusId,
        mediaFile: mediaFile,
        remotePath: remotePath,
        uploadTask: uploadTask,
        createdAt: DateTime.now(),
      );

      _activeSessions[sessionId] = session;

      // Track upload progress
      uploadTask.snapshotEvents.listen(
        (snapshot) {
          final progress = snapshot.bytesTransferred / snapshot.totalBytes;
          session.progress = progress;
          onProgress?.call(progress);
        },
        onError: (error) {
          session.error = error.toString();
          _activeSessions.remove(sessionId);
        },
      );

      // Wait for completion
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      session.downloadUrl = downloadUrl;
      session.progress = 1.0;

      return downloadUrl;
    } catch (e) {
      throw Exception('Upload failed: $e');
    }
  }

  /// Resume failed upload
  Future<String?> resumeUpload(String sessionId) async {
    final session = _activeSessions[sessionId];
    if (session == null) return null;

    try {
      // Check if file still exists on server
      final ref = _storage.ref().child(session.remotePath);

      try {
        // Try to get existing download URL
        final downloadUrl = await ref.getDownloadURL();
        session.downloadUrl = downloadUrl;
        session.progress = 1.0;
        return downloadUrl;
      } catch (e) {
        // File doesn't exist, restart upload
        return await startResumableUpload(
          statusId: session.statusId,
          mediaFile: session.mediaFile,
          userId: session.remotePath.split('/')[1], // Extract userId from path
        );
      }
    } catch (e) {
      session.error = e.toString();
      return null;
    }
  }

  /// Cancel upload
  Future<void> cancelUpload(String sessionId) async {
    final session = _activeSessions[sessionId];
    if (session?.uploadTask != null) {
      await session!.uploadTask!.cancel();
    }
    _activeSessions.remove(sessionId);
  }

  /// Get upload progress
  double getUploadProgress(String sessionId) {
    return _activeSessions[sessionId]?.progress ?? 0.0;
  }

  /// Get active upload sessions
  List<UploadSession> getActiveSessions() {
    return _activeSessions.values.toList();
  }

  /// Clean up completed sessions
  void cleanupSessions() {
    _activeSessions.removeWhere((key, session) => session.progress >= 1.0 || session.error != null);
  }

  // Private helper methods
  Future<ProcessedMedia> _processImage(File file) async {
    try {
      // Generate thumbnail
      final thumbnail = await _generateImageThumbnail(file);

      return ProcessedMedia(
        file: file,
        thumbnail: thumbnail,
      );
    } catch (e) {
      return ProcessedMedia(file: file, error: 'Image processing failed: $e');
    }
  }

  Future<ProcessedMedia> _processVideo(File file, int maxDuration) async {
    try {
      // Check video duration (simplified - in real app, use video_player or similar)
      // For now, assume duration is valid

      // Generate video thumbnail
      final thumbnail = await _generateVideoThumbnail(file);

      return ProcessedMedia(
        file: file,
        thumbnail: thumbnail,
        duration: 15, // Placeholder duration
      );
    } catch (e) {
      return ProcessedMedia(file: file, error: 'Video processing failed: $e');
    }
  }

  Future<ProcessedMedia> _processAudio(File file, int maxDuration) async {
    try {
      // For audio, we don't generate thumbnails
      // Duration check would be done with audio processing library

      return ProcessedMedia(
        file: file,
        duration: 20, // Placeholder duration
      );
    } catch (e) {
      return ProcessedMedia(file: file, error: 'Audio processing failed: $e');
    }
  }

  Future<File?> _generateImageThumbnail(File imageFile) async {
    try {
      // Simplified thumbnail generation - in production, use image processing library
      // For now, just copy the original file as thumbnail
      final tempDir = await getTemporaryDirectory();
      final thumbnailFile = File('${tempDir.path}/thumb_${path.basename(imageFile.path)}');
      await imageFile.copy(thumbnailFile.path);
      return thumbnailFile;
    } catch (e) {
      AppLogging.logError('Failed to generate image thumbnail: $e');
      return null;
    }
  }

  Future<File?> _generateVideoThumbnail(File videoFile) async {
    try {
      // Simplified video thumbnail generation - in production, use video processing library
      // For now, return null (no thumbnail)
      AppLogging.logInfo('Video thumbnail generation not implemented yet');
      return null;
    } catch (e) {
      AppLogging.logError('Failed to generate video thumbnail: $e');
      return null;
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Dispose resources
  void dispose() {
    // Cancel all active uploads
    for (final session in _activeSessions.values) {
      session.uploadTask?.cancel();
    }
    _activeSessions.clear();
  }
}
