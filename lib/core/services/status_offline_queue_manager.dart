import 'dart:math';
import 'package:chattyapp/core/services/offline_queue_manager.dart';

/// Specialized offline queue item for Status operations with enhanced retry logic
class StatusOfflineQueueItem extends OfflineQueueItem {
  final String? statusId;
  final String? mediaPath;
  final String? thumbnailPath;
  final Map<String, dynamic>? privacySettings;

  StatusOfflineQueueItem({
    required super.id,
    required super.operationType,
    required super.messageId,
    required super.chatId,
    required super.payload,
    required super.createdAt,
    super.retryCount = 0,
    super.lastRetryAt,
    super.priority = 0,
    this.statusId,
    this.mediaPath,
    this.thumbnailPath,
    this.privacySettings,
  });

  /// Specialized retry logic for status operations
  @override
  Duration get backoffDelay {
    switch (operationType) {
      case OfflineOperationType.createStatus:
        // Standard exponential backoff for status creation
        return Duration(seconds: min(pow(2, retryCount).toInt(), 300));

      case OfflineOperationType.uploadStatusMedia:
        // Longer backoff for media uploads due to potential network issues
        return Duration(seconds: min(pow(3, retryCount).toInt(), 600));

      case OfflineOperationType.viewStatus:
      case OfflineOperationType.reactToStatus:
        // Shorter backoff for lightweight operations
        return Duration(seconds: min(pow(1.5, retryCount).toInt(), 60));

      case OfflineOperationType.deleteStatus:
        // Medium backoff for delete operations
        return Duration(seconds: min(pow(2, retryCount).toInt(), 180));

      default:
        return super.backoffDelay;
    }
  }

  /// Check if max retries exceeded (varies by operation type)
  @override
  bool get maxRetriesExceeded {
    switch (operationType) {
      case OfflineOperationType.uploadStatusMedia:
        return retryCount >= 3; // Fewer retries for media uploads

      case OfflineOperationType.viewStatus:
      case OfflineOperationType.reactToStatus:
        return retryCount >= 2; // Even fewer for lightweight operations

      case OfflineOperationType.createStatus:
      case OfflineOperationType.deleteStatus:
        return retryCount >= 5; // Standard retry count

      default:
        return super.maxRetriesExceeded;
    }
  }

  /// Check if operation is time-sensitive (should be dropped if too old)
  bool get isTimeSensitive {
    switch (operationType) {
      case OfflineOperationType.viewStatus:
      case OfflineOperationType.reactToStatus:
        // These operations lose relevance quickly
        return DateTime.now().difference(createdAt) > Duration(minutes: 30);

      case OfflineOperationType.createStatus:
        // Status creation should happen within reasonable time
        return DateTime.now().difference(createdAt) > Duration(hours: 2);

      default:
        return false;
    }
  }

  @override
  Map<String, dynamic> toMap() {
    final map = super.toMap();
    map.addAll({
      'statusId': statusId,
      'mediaPath': mediaPath,
      'thumbnailPath': thumbnailPath,
      'privacySettings': privacySettings,
    });
    return map;
  }

  factory StatusOfflineQueueItem.fromMap(Map<String, dynamic> map) {
    final baseItem = OfflineQueueItem.fromMap(map);
    return StatusOfflineQueueItem(
      id: baseItem.id,
      operationType: baseItem.operationType,
      messageId: baseItem.messageId,
      chatId: baseItem.chatId,
      payload: baseItem.payload,
      createdAt: baseItem.createdAt,
      retryCount: baseItem.retryCount,
      lastRetryAt: baseItem.lastRetryAt,
      priority: baseItem.priority,
      statusId: map['statusId'],
      mediaPath: map['mediaPath'],
      thumbnailPath: map['thumbnailPath'],
      privacySettings: map['privacySettings'],
    );
  }

  @override
  StatusOfflineQueueItem copyWith({
    int? retryCount,
    DateTime? lastRetryAt,
    int? priority,
    String? statusId,
    String? mediaPath,
    String? thumbnailPath,
    Map<String, dynamic>? privacySettings,
  }) {
    return StatusOfflineQueueItem(
      id: id,
      operationType: operationType,
      messageId: messageId,
      chatId: chatId,
      payload: payload,
      createdAt: createdAt,
      retryCount: retryCount ?? this.retryCount,
      lastRetryAt: lastRetryAt ?? this.lastRetryAt,
      priority: priority ?? this.priority,
      statusId: statusId ?? this.statusId,
      mediaPath: mediaPath ?? this.mediaPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      privacySettings: privacySettings ?? this.privacySettings,
    );
  }
}

/// Extension to OfflineQueueManager for Status-specific operations
extension StatusOfflineQueueExtension on OfflineQueueManager {
  /// Enqueue a status creation operation
  Future<String> enqueueStatusCreation({
    required String statusId,
    required Map<String, dynamic> statusData,
    String? mediaPath,
    String? thumbnailPath,
    Map<String, dynamic>? privacySettings,
  }) async {
    return await enqueue(
      operationType: OfflineOperationType.createStatus,
      messageId: statusId,
      chatId: statusData['userId'] ?? '',
      payload: {
        'statusId': statusId,
        'statusData': statusData,
        'mediaPath': mediaPath,
        'thumbnailPath': thumbnailPath,
        'privacySettings': privacySettings,
        'clientTimestamp': DateTime.now().millisecondsSinceEpoch,
      },
      priority: 10, // High priority for status creation
    );
  }

  /// Enqueue a status media upload operation
  Future<String> enqueueStatusMediaUpload({
    required String statusId,
    required String mediaPath,
    String? thumbnailPath,
  }) async {
    return await enqueue(
      operationType: OfflineOperationType.uploadStatusMedia,
      messageId: statusId,
      chatId: statusId,
      payload: {
        'statusId': statusId,
        'mediaPath': mediaPath,
        'thumbnailPath': thumbnailPath,
        'uploadSessionId': DateTime.now().millisecondsSinceEpoch.toString(),
      },
      priority: 8, // High priority for media uploads
    );
  }

  /// Enqueue a status view operation
  Future<String> enqueueStatusView({
    required String statusId,
    required String viewerId,
    String? deviceId,
  }) async {
    return await enqueue(
      operationType: OfflineOperationType.viewStatus,
      messageId: statusId,
      chatId: viewerId,
      payload: {
        'statusId': statusId,
        'viewerId': viewerId,
        'deviceId': deviceId,
        'viewedAt': DateTime.now().millisecondsSinceEpoch,
      },
      priority: 3, // Lower priority for view tracking
    );
  }

  /// Enqueue a status reaction operation
  Future<String> enqueueStatusReaction({
    required String statusId,
    required String userId,
    required String emoji,
  }) async {
    return await enqueue(
      operationType: OfflineOperationType.reactToStatus,
      messageId: statusId,
      chatId: userId,
      payload: {
        'statusId': statusId,
        'userId': userId,
        'emoji': emoji,
        'reactedAt': DateTime.now().millisecondsSinceEpoch,
      },
      priority: 5, // Medium priority for reactions
    );
  }

  /// Enqueue a status deletion operation
  Future<String> enqueueStatusDeletion({
    required String statusId,
    required String userId,
  }) async {
    return await enqueue(
      operationType: OfflineOperationType.deleteStatus,
      messageId: statusId,
      chatId: userId,
      payload: {
        'statusId': statusId,
        'userId': userId,
        'deletedAt': DateTime.now().millisecondsSinceEpoch,
      },
      priority: 7, // High priority for deletions
    );
  }

  /// Clean up time-sensitive operations that are too old
  Future<void> cleanupTimeSensitiveOperations() async {
    final items = await getPendingItems();

    for (final item in items) {
      if (item is StatusOfflineQueueItem && item.isTimeSensitive) {
        await dequeue(item.id);
      }
    }
  }
}
