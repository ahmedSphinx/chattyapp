import 'dart:io';

import 'package:chattyapp/core/database/local_database_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

/// Configuration for media cleanup
class MediaCleanupConfig {
  /// TTL for failed upload files (default: 24 hours)
  final Duration failedUploadTtl;

  /// TTL for successful upload local copies (default: 7 days)
  final Duration successfulUploadTtl;

  /// TTL for temporary recording files (default: 1 hour)
  final Duration tempRecordingTtl;

  /// Maximum total cache size in bytes (default: 500 MB)
  final int maxCacheSizeBytes;

  const MediaCleanupConfig({
    this.failedUploadTtl = const Duration(hours: 24),
    this.successfulUploadTtl = const Duration(days: 7),
    this.tempRecordingTtl = const Duration(hours: 1),
    this.maxCacheSizeBytes = 500 * 1024 * 1024, // 500 MB
  });
}

/// Cleanup result statistics
class CleanupResult {
  final int filesDeleted;
  final int bytesFreed;
  final int errors;
  final List<String> errorMessages;

  CleanupResult({
    required this.filesDeleted,
    required this.bytesFreed,
    required this.errors,
    this.errorMessages = const [],
  });

  @override
  String toString() {
    return 'CleanupResult(deleted: $filesDeleted, freed: ${_formatBytes(bytesFreed)}, errors: $errors)';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Service for cleaning up temporary and cached media files
class MediaCleanupService {
  final LocalDatabaseService _databaseService;
  final MediaCleanupConfig config;

  MediaCleanupService({
    required LocalDatabaseService databaseService,
    this.config = const MediaCleanupConfig(),
  }) : _databaseService = databaseService;

  /// Run full cleanup
  Future<CleanupResult> runFullCleanup() async {
    int totalFilesDeleted = 0;
    int totalBytesFreed = 0;
    int totalErrors = 0;
    List<String> errorMessages = [];

    // 1. Clean orphaned temp files
    final tempResult = await cleanTempFiles();
    totalFilesDeleted += tempResult.filesDeleted;
    totalBytesFreed += tempResult.bytesFreed;
    totalErrors += tempResult.errors;
    errorMessages.addAll(tempResult.errorMessages);

    // 2. Clean failed upload files
    final failedResult = await cleanFailedUploads();
    totalFilesDeleted += failedResult.filesDeleted;
    totalBytesFreed += failedResult.bytesFreed;
    totalErrors += failedResult.errors;
    errorMessages.addAll(failedResult.errorMessages);

    // 3. Clean old successful upload local copies
    final oldResult = await cleanOldLocalCopies();
    totalFilesDeleted += oldResult.filesDeleted;
    totalBytesFreed += oldResult.bytesFreed;
    totalErrors += oldResult.errors;
    errorMessages.addAll(oldResult.errorMessages);

    // 4. Enforce cache size limit
    final cacheResult = await enforceCacheSizeLimit();
    totalFilesDeleted += cacheResult.filesDeleted;
    totalBytesFreed += cacheResult.bytesFreed;
    totalErrors += cacheResult.errors;
    errorMessages.addAll(cacheResult.errorMessages);

    return CleanupResult(
      filesDeleted: totalFilesDeleted,
      bytesFreed: totalBytesFreed,
      errors: totalErrors,
      errorMessages: errorMessages,
    );
  }

  /// Clean temporary files (recordings, temp downloads)
  Future<CleanupResult> cleanTempFiles() async {
    int filesDeleted = 0;
    int bytesFreed = 0;
    int errors = 0;
    List<String> errorMessages = [];

    try {
      final tempDir = await getTemporaryDirectory();
      final cutoff = DateTime.now().subtract(config.tempRecordingTtl);

      // Clean audio recordings
      final audioDir = Directory(p.join(tempDir.path));
      if (await audioDir.exists()) {
        await for (final entity in audioDir.list()) {
          if (entity is File) {
            final fileName = p.basename(entity.path);
            // Match audio recording pattern: audio_*.m4a
            if (fileName.startsWith('audio_') && fileName.endsWith('.m4a')) {
              try {
                final stat = await entity.stat();
                if (stat.modified.isBefore(cutoff)) {
                  final size = stat.size;
                  await entity.delete();
                  filesDeleted++;
                  bytesFreed += size;
                }
              } catch (e) {
                errors++;
                errorMessages.add('Failed to delete ${entity.path}: $e');
              }
            }
          }
        }
      }
    } catch (e) {
      errors++;
      errorMessages.add('Failed to clean temp files: $e');
    }

    return CleanupResult(
      filesDeleted: filesDeleted,
      bytesFreed: bytesFreed,
      errors: errors,
      errorMessages: errorMessages,
    );
  }

  /// Clean files from failed uploads
  Future<CleanupResult> cleanFailedUploads() async {
    int filesDeleted = 0;
    int bytesFreed = 0;
    int errors = 0;
    List<String> errorMessages = [];

    try {
      final db = await _databaseService.database;
      final cutoff = DateTime.now().subtract(config.failedUploadTtl);

      // Get failed messages with local paths
      final failedMessages = await db.query(
        'messages',
        columns: ['id', 'localPath', 'timestamp'],
        where: 'status = ? AND localPath IS NOT NULL AND timestamp < ?',
        whereArgs: ['failed', cutoff.millisecondsSinceEpoch],
      );

      for (final message in failedMessages) {
        final localPath = message['localPath'] as String?;
        if (localPath != null) {
          try {
            final file = File(localPath);
            if (await file.exists()) {
              final size = await file.length();
              await file.delete();
              filesDeleted++;
              bytesFreed += size;

              // Also delete parent directory if empty
              final parent = file.parent;
              if (await parent.exists()) {
                final contents = await parent.list().toList();
                if (contents.isEmpty) {
                  await parent.delete();
                }
              }
            }

            // Clear localPath in database
            await db.update(
              'messages',
              {'localPath': null},
              where: 'id = ?',
              whereArgs: [message['id']],
            );
          } catch (e) {
            errors++;
            errorMessages.add('Failed to delete $localPath: $e');
          }
        }
      }
    } catch (e) {
      errors++;
      errorMessages.add('Failed to clean failed uploads: $e');
    }

    return CleanupResult(
      filesDeleted: filesDeleted,
      bytesFreed: bytesFreed,
      errors: errors,
      errorMessages: errorMessages,
    );
  }

  /// Clean local copies of successfully uploaded files
  Future<CleanupResult> cleanOldLocalCopies() async {
    int filesDeleted = 0;
    int bytesFreed = 0;
    int errors = 0;
    List<String> errorMessages = [];

    try {
      final db = await _databaseService.database;
      final cutoff = DateTime.now().subtract(config.successfulUploadTtl);

      // Get sent messages with both fileUrl and localPath (uploaded but local copy exists)
      final sentMessages = await db.query(
        'messages',
        columns: ['id', 'localPath', 'timestamp', 'isStarred'],
        where: 'status = ? AND localPath IS NOT NULL AND mediaUrl IS NOT NULL AND timestamp < ? AND isStarred = 0',
        whereArgs: ['sent', cutoff.millisecondsSinceEpoch],
      );

      for (final message in sentMessages) {
        final localPath = message['localPath'] as String?;
        if (localPath != null) {
          try {
            final file = File(localPath);
            if (await file.exists()) {
              final size = await file.length();
              await file.delete();
              filesDeleted++;
              bytesFreed += size;

              // Also delete parent directory if empty
              final parent = file.parent;
              if (await parent.exists()) {
                final contents = await parent.list().toList();
                if (contents.isEmpty) {
                  await parent.delete();
                }
              }
            }

            // Clear localPath in database (keep mediaUrl)
            await db.update(
              'messages',
              {'localPath': null},
              where: 'id = ?',
              whereArgs: [message['id']],
            );
          } catch (e) {
            errors++;
            errorMessages.add('Failed to delete $localPath: $e');
          }
        }
      }
    } catch (e) {
      errors++;
      errorMessages.add('Failed to clean old local copies: $e');
    }

    return CleanupResult(
      filesDeleted: filesDeleted,
      bytesFreed: bytesFreed,
      errors: errors,
      errorMessages: errorMessages,
    );
  }

  /// Enforce maximum cache size using LRU eviction
  Future<CleanupResult> enforceCacheSizeLimit() async {
    int filesDeleted = 0;
    int bytesFreed = 0;
    int errors = 0;
    List<String> errorMessages = [];

    try {
      final appDir = await getApplicationDocumentsDirectory();
      final mediaDir = Directory(p.join(appDir.path, 'media'));

      if (!await mediaDir.exists()) {
        return CleanupResult(
          filesDeleted: 0,
          bytesFreed: 0,
          errors: 0,
        );
      }

      // Get all files with their sizes and modification times
      final files = <_FileInfo>[];
      await for (final entity in mediaDir.list(recursive: true)) {
        if (entity is File) {
          try {
            final stat = await entity.stat();
            files.add(_FileInfo(
              path: entity.path,
              size: stat.size,
              modified: stat.modified,
            ));
          } catch (e) {
            // Skip files we can't stat
          }
        }
      }

      // Calculate total size
      int totalSize = files.fold(0, (sum, f) => sum + f.size);

      if (totalSize <= config.maxCacheSizeBytes) {
        return CleanupResult(
          filesDeleted: 0,
          bytesFreed: 0,
          errors: 0,
        );
      }

      // Sort by modification time (oldest first) for LRU eviction
      files.sort((a, b) => a.modified.compareTo(b.modified));

      // Delete oldest files until under limit
      for (final fileInfo in files) {
        if (totalSize <= config.maxCacheSizeBytes) break;

        try {
          final file = File(fileInfo.path);
          await file.delete();
          filesDeleted++;
          bytesFreed += fileInfo.size;
          totalSize -= fileInfo.size;
        } catch (e) {
          errors++;
          errorMessages.add('Failed to delete ${fileInfo.path}: $e');
        }
      }
    } catch (e) {
      errors++;
      errorMessages.add('Failed to enforce cache limit: $e');
    }

    return CleanupResult(
      filesDeleted: filesDeleted,
      bytesFreed: bytesFreed,
      errors: errors,
      errorMessages: errorMessages,
    );
  }

  /// Get current cache size in bytes
  Future<int> getCacheSize() async {
    int totalSize = 0;

    try {
      final appDir = await getApplicationDocumentsDirectory();
      final mediaDir = Directory(p.join(appDir.path, 'media'));

      if (await mediaDir.exists()) {
        await for (final entity in mediaDir.list(recursive: true)) {
          if (entity is File) {
            try {
              totalSize += await entity.length();
            } catch (e) {
              // Skip files we can't read
            }
          }
        }
      }
    } catch (e) {
      // Return 0 on error
    }

    return totalSize;
  }

  /// Get cache statistics
  Future<Map<String, dynamic>> getCacheStats() async {
    final cacheSize = await getCacheSize();
    final dbSize = await _databaseService.getDatabaseSize();

    return {
      'cacheSizeBytes': cacheSize,
      'cacheSizeFormatted': _formatBytes(cacheSize),
      'databaseSizeBytes': dbSize,
      'databaseSizeFormatted': _formatBytes(dbSize),
      'totalSizeBytes': cacheSize + dbSize,
      'totalSizeFormatted': _formatBytes(cacheSize + dbSize),
      'maxCacheSizeBytes': config.maxCacheSizeBytes,
      'maxCacheSizeFormatted': _formatBytes(config.maxCacheSizeBytes),
      'usagePercent': (cacheSize / config.maxCacheSizeBytes * 100).toStringAsFixed(1),
    };
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _FileInfo {
  final String path;
  final int size;
  final DateTime modified;

  _FileInfo({
    required this.path,
    required this.size,
    required this.modified,
  });
}
