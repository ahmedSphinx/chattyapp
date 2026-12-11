import 'dart:io';

import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// File validation result
class FileValidationResult {
  final bool isValid;
  final String? errorMessage;
  final int? fileSizeBytes;
  final String? mimeType;
  final String? fileHash;

  const FileValidationResult({
    required this.isValid,
    this.errorMessage,
    this.fileSizeBytes,
    this.mimeType,
    this.fileHash,
  });

  factory FileValidationResult.valid({
    required int fileSizeBytes,
    String? mimeType,
    String? fileHash,
  }) {
    return FileValidationResult(
      isValid: true,
      fileSizeBytes: fileSizeBytes,
      mimeType: mimeType,
      fileHash: fileHash,
    );
  }

  factory FileValidationResult.invalid(String errorMessage) {
    return FileValidationResult(
      isValid: false,
      errorMessage: errorMessage,
    );
  }
}

/// File size limits per message type (in bytes)
class FileSizeLimits {
  static const int image = 16 * 1024 * 1024; // 16 MB
  static const int video = 100 * 1024 * 1024; // 100 MB
  static const int audio = 16 * 1024 * 1024; // 16 MB
  static const int document = 100 * 1024 * 1024; // 100 MB
  static const int voiceNote = 16 * 1024 * 1024; // 16 MB

  static int getLimit(MessageType type) {
    switch (type) {
      case MessageType.image:
        return image;
      case MessageType.video:
        return video;
      case MessageType.audio:
        return audio;
      case MessageType.file:
      case MessageType.document:
        return document;
      default:
        return document;
    }
  }

  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

/// Allowed file extensions per message type
class AllowedExtensions {
  static const List<String> image = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'heif', 'bmp'];
  static const List<String> video = ['mp4', 'mov', 'avi', 'mkv', 'webm', '3gp', 'm4v'];
  static const List<String> audio = ['mp3', 'wav', 'aac', 'm4a', 'ogg', 'flac', 'wma', 'opus'];
  static const List<String> document = ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'rtf', 'csv', 'zip', 'rar', '7z', 'tar', 'gz'];

  static List<String> getExtensions(MessageType type) {
    switch (type) {
      case MessageType.image:
        return image;
      case MessageType.video:
        return video;
      case MessageType.audio:
        return audio;
      case MessageType.file:
      case MessageType.document:
        return document;
      default:
        return [...image, ...video, ...audio, ...document];
    }
  }
}

/// Validates files before upload
class FileValidator {
  /// Validate a file for a specific message type
  static Future<FileValidationResult> validate(
    File file,
    MessageType messageType,
  ) async {
    // Check if file exists
    if (!await file.exists()) {
      return FileValidationResult.invalid('File does not exist');
    }

    // Get file size
    final fileSize = await file.length();
    if (fileSize == 0) {
      return FileValidationResult.invalid('File is empty');
    }

    // Check file size limit
    final sizeLimit = FileSizeLimits.getLimit(messageType);
    if (fileSize > sizeLimit) {
      return FileValidationResult.invalid(
        'File size (${FileSizeLimits.formatSize(fileSize)}) exceeds limit of ${FileSizeLimits.formatSize(sizeLimit)}',
      );
    }

    // Check file extension
    final extension = p.extension(file.path).toLowerCase().replaceFirst('.', '');
    final allowedExtensions = AllowedExtensions.getExtensions(messageType);
    if (!allowedExtensions.contains(extension)) {
      return FileValidationResult.invalid(
        'File type .$extension is not allowed for ${messageType.name}. Allowed: ${allowedExtensions.join(", ")}',
      );
    }

    // Validate file header (magic bytes) for images
    if (messageType == MessageType.image) {
      final isValidImage = await _validateImageHeader(file);
      if (!isValidImage) {
        return FileValidationResult.invalid(
          'File does not appear to be a valid image',
        );
      }
    }

    // Calculate file hash for deduplication
    final fileHash = await calculateFileHash(file);

    return FileValidationResult.valid(
      fileSizeBytes: fileSize,
      mimeType: _getMimeType(extension),
      fileHash: fileHash,
    );
  }

  /// Calculate MD5 hash of file for deduplication
  static Future<String> calculateFileHash(File file) async {
    final bytes = await file.readAsBytes();
    final digest = md5.convert(bytes);
    return digest.toString();
  }

  /// Validate image file header (magic bytes)
  static Future<bool> _validateImageHeader(File file) async {
    try {
      final bytes = await file.openRead(0, 12).first;

      // JPEG: FF D8 FF
      if (bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
        return true;
      }

      // PNG: 89 50 4E 47 0D 0A 1A 0A
      if (bytes.length >= 8 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
        return true;
      }

      // GIF: 47 49 46 38
      if (bytes.length >= 4 && bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x38) {
        return true;
      }

      // WebP: 52 49 46 46 ... 57 45 42 50
      if (bytes.length >= 12 && bytes[0] == 0x52 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x46 && bytes[8] == 0x57 && bytes[9] == 0x45 && bytes[10] == 0x42 && bytes[11] == 0x50) {
        return true;
      }

      // BMP: 42 4D
      if (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
        return true;
      }

      // HEIC/HEIF: Check for ftyp box
      if (bytes.length >= 12) {
        final ftypCheck = String.fromCharCodes(bytes.sublist(4, 8));
        if (ftypCheck == 'ftyp') {
          return true;
        }
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get MIME type from extension
  static String? _getMimeType(String extension) {
    final mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'webp': 'image/webp',
      'heic': 'image/heic',
      'heif': 'image/heif',
      'bmp': 'image/bmp',
      'mp4': 'video/mp4',
      'mov': 'video/quicktime',
      'avi': 'video/x-msvideo',
      'mkv': 'video/x-matroska',
      'webm': 'video/webm',
      '3gp': 'video/3gpp',
      'm4v': 'video/x-m4v',
      'mp3': 'audio/mpeg',
      'wav': 'audio/wav',
      'aac': 'audio/aac',
      'm4a': 'audio/mp4',
      'ogg': 'audio/ogg',
      'flac': 'audio/flac',
      'wma': 'audio/x-ms-wma',
      'opus': 'audio/opus',
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'txt': 'text/plain',
      'rtf': 'application/rtf',
      'csv': 'text/csv',
      'zip': 'application/zip',
      'rar': 'application/vnd.rar',
      '7z': 'application/x-7z-compressed',
      'tar': 'application/x-tar',
      'gz': 'application/gzip',
    };
    return mimeTypes[extension];
  }

  /// Check if a file with the same hash already exists in the chat
  /// Returns the existing file URL if found, null otherwise
  static Future<String?> findDuplicateFile(
    String fileHash,
    String chatId,
    Future<List<Map<String, dynamic>>> Function(String chatId) getMediaMessages,
  ) async {
    final messages = await getMediaMessages(chatId);
    for (final message in messages) {
      if (message['fileHash'] == fileHash && message['fileUrl'] != null) {
        return message['fileUrl'] as String;
      }
    }
    return null;
  }
}
