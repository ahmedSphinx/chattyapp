import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:chattyapp/features/status/domain/entities/status_collection.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/domain/entities/status_privacy_settings.dart';
import 'package:chattyapp/features/status/domain/repositories/status_repository.dart';
import 'package:chattyapp/features/status/data/datasources/status_remote_data_source.dart';
import 'package:chattyapp/features/status/data/datasources/status_local_data_source.dart';
import 'package:chattyapp/core/services/offline_queue_manager.dart';

import '../../../../core/services/app_logging_service.dart';

class StatusRepositoryImpl implements StatusRepository {
  final StatusRemoteDataSource _remoteDataSource;
  final StatusLocalDataSource _localDataSource;
  final OfflineQueueManager _offlineQueue;
  final Connectivity _connectivity;
  final FirebaseAuth _auth;

  StatusRepositoryImpl({
    required StatusRemoteDataSource remoteDataSource,
    required StatusLocalDataSource localDataSource,
    required OfflineQueueManager offlineQueue,
    required Connectivity connectivity,
    required FirebaseAuth auth,
  })  : _remoteDataSource = remoteDataSource,
        _localDataSource = localDataSource,
        _offlineQueue = offlineQueue,
        _connectivity = connectivity,
        _auth = auth;

  String get _currentUserId => _auth.currentUser?.uid ?? '';

  @override
  Future<List<StatusCollection>> getStatusCollections(String userId) async {
    try {
      // Always return local data first for immediate UI response
      final localCollections = await _localDataSource.getStatusCollections();

      // Try to sync with remote if online
      if (await _isOnline()) {
        try {
          final remoteCollections = await _remoteDataSource.getStatusCollections(userId);

          // Save remote data locally
          for (final collection in remoteCollections) {
            await _localDataSource.saveStatusCollection(collection);
          }

          return remoteCollections;
        } catch (e) {
          // If remote fails, return local data
          AppLogging.logError('Failed to sync status collections: $e');
        }
      }

      return localCollections;
    } catch (e) {
      throw Exception('Failed to get status collections: $e');
    }
  }

  @override
  Future<StatusCollection?> getOwnStatus(String userId) async {
    try {
      final localStatus = await _localDataSource.getOwnStatus(userId);

      if (await _isOnline()) {
        try {
          final remoteStatus = await _remoteDataSource.getOwnStatus(userId);
          if (remoteStatus != null) {
            await _localDataSource.saveStatusCollection(remoteStatus);
            return remoteStatus;
          }
        } catch (e) {
          AppLogging.logError('Failed to sync own status: $e');
        }
      }

      return localStatus;
    } catch (e) {
      throw Exception('Failed to get own status: $e');
    }
  }

  @override
  Future<StatusCollection?> getStatusCollection(String userId) async {
    try {
      final localCollection = await _localDataSource.getStatusCollection(userId);

      if (await _isOnline()) {
        try {
          final remoteCollections = await _remoteDataSource.getStatusCollections(_currentUserId);
          final remoteCollection = remoteCollections.firstWhere(
            (c) => c.userId == userId,
            orElse: () => throw Exception('Collection not found'),
          );

          await _localDataSource.saveStatusCollection(remoteCollection);
          return remoteCollection;
        } catch (e) {
          AppLogging.logError('Failed to sync status collection: $e');
        }
      }

      return localCollection;
    } catch (e) {
      throw Exception('Failed to get status collection: $e');
    }
  }

  @override
  Future<StatusItem> createTextStatus({
    required String userId,
    required String text,
    String backgroundColor = '#FF5722',
    String font = 'default',
    StatusPrivacySettings privacySettings = const StatusPrivacySettings(),
  }) async {
    try {
      final statusId = generateStatusItemId();
      final now = DateTime.now();

      final item = StatusItem(
        id: statusId,
        userId: userId,
        type: StatusType.text,
        textContent: StatusTextContent(
          text: text,
          backgroundColor: backgroundColor,
          font: font,
        ),
        createdAt: now,
        expiresAt: now.add(Duration(hours: 24)),
        isMine: userId == _currentUserId,
        uploadStatus: StatusUploadStatus.pending,
      );

      // Save locally first
      await _localDataSource.saveStatusItem(item);

      if (await _isOnline()) {
        try {
          final uploadedItem = await _remoteDataSource.createStatus(item);
          await _localDataSource.saveStatusItem(uploadedItem);
          return uploadedItem;
        } catch (e) {
          // Queue for offline processing
          await _offlineQueue.enqueue(
            operationType: OfflineOperationType.createStatus,
            messageId: statusId,
            chatId: userId,
            payload: {
              'statusData': item.toMap(),
              'privacySettings': privacySettings.toMap(),
            },
            priority: 10,
          );
          throw e;
        }
      } else {
        // Queue for offline processing
        await _offlineQueue.enqueue(
          operationType: OfflineOperationType.createStatus,
          messageId: statusId,
          chatId: userId,
          payload: {
            'statusData': item.toMap(),
            'privacySettings': privacySettings.toMap(),
          },
          priority: 10,
        );
      }

      return item;
    } catch (e) {
      throw Exception('Failed to create text status: $e');
    }
  }

  @override
  Future<StatusItem> createMediaStatus({
    required String userId,
    required File mediaFile,
    required StatusType mediaType,
    String? caption,
    StatusPrivacySettings privacySettings = const StatusPrivacySettings(),
  }) async {
    try {
      final statusId = generateStatusItemId();
      final now = DateTime.now();

      final item = StatusItem(
        id: statusId,
        userId: userId,
        type: mediaType,
        localPath: mediaFile.path,
        caption: caption,
        createdAt: now,
        expiresAt: now.add(Duration(hours: 24)),
        isMine: userId == _currentUserId,
        uploadStatus: StatusUploadStatus.pending,
      );

      // Save locally first
      await _localDataSource.saveStatusItem(item);

      if (await _isOnline()) {
        try {
          // Upload media first
          final mediaPath = 'status_media/$userId/$statusId/${mediaFile.path.split('/').last}';
          final mediaUrl = await _remoteDataSource.uploadMedia(mediaFile, mediaPath);

          final uploadedItem = item.copyWith(
            mediaUrl: mediaUrl,
            uploadStatus: StatusUploadStatus.uploaded,
          );

          // Create status with media URL
          final createdItem = await _remoteDataSource.createStatus(uploadedItem);
          await _localDataSource.saveStatusItem(createdItem);
          return createdItem;
        } catch (e) {
          // Queue for offline processing
          await _offlineQueue.enqueue(
            operationType: OfflineOperationType.uploadStatusMedia,
            messageId: statusId,
            chatId: userId,
            payload: {
              'statusId': statusId,
              'mediaPath': mediaFile.path,
            },
            priority: 8,
          );
          throw e;
        }
      } else {
        // Queue for offline processing
        await _offlineQueue.enqueue(
          operationType: OfflineOperationType.uploadStatusMedia,
          messageId: statusId,
          chatId: userId,
          payload: {
            'statusId': statusId,
            'mediaPath': mediaFile.path,
          },
          priority: 8,
        );
      }

      return item;
    } catch (e) {
      throw Exception('Failed to create media status: $e');
    }
  }

  @override
  Future<void> deleteStatus(String statusId, String userId) async {
    try {
      // Delete locally first
      await _localDataSource.deleteStatusItem(statusId);

      if (await _isOnline()) {
        try {
          await _remoteDataSource.deleteStatus(statusId, userId);
        } catch (e) {
          // Queue for offline processing
          await _offlineQueue.enqueue(
            operationType: OfflineOperationType.deleteStatus,
            messageId: statusId,
            chatId: userId,
            payload: {
              'statusId': statusId,
              'userId': userId,
            },
            priority: 7,
          );
          throw e;
        }
      } else {
        // Queue for offline processing
        await _offlineQueue.enqueue(
          operationType: OfflineOperationType.deleteStatus,
          messageId: statusId,
          chatId: userId,
          payload: {
            'statusId': statusId,
            'userId': userId,
          },
          priority: 7,
        );
      }
    } catch (e) {
      throw Exception('Failed to delete status: $e');
    }
  }

  @override
  Future<StatusItem?> getStatusItem(String statusId) async {
    // Implementation would search through collections
    // For now, simplified approach
    return null;
  }

  @override
  Future<List<StatusItem>> getStatusItems(String userId) async {
    final collection = await getStatusCollection(userId);
    return collection?.items ?? [];
  }

  @override
  Future<void> markStatusViewed(String statusId, String viewerId, {String? deviceId}) async {
    try {
      // Mark locally first
      await _localDataSource.markStatusViewed(statusId, viewerId);

      if (await _isOnline()) {
        try {
          await _remoteDataSource.markStatusViewed(statusId, viewerId, deviceId: deviceId);
        } catch (e) {
          // Queue for offline processing
          await _offlineQueue.enqueue(
            operationType: OfflineOperationType.viewStatus,
            messageId: statusId,
            chatId: viewerId,
            payload: {
              'statusId': statusId,
              'viewerId': viewerId,
              'deviceId': deviceId,
            },
            priority: 3,
          );
        }
      } else {
        // Queue for offline processing
        await _offlineQueue.enqueue(
          operationType: OfflineOperationType.viewStatus,
          messageId: statusId,
          chatId: viewerId,
          payload: {
            'statusId': statusId,
            'viewerId': viewerId,
            'deviceId': deviceId,
          },
          priority: 3,
        );
      }
    } catch (e) {
      // Non-critical error, don't throw
      AppLogging.logError('Failed to mark status as viewed: $e');
    }
  }

  @override
  Future<List<StatusViewer>> getStatusViewers(String statusId, String requesterId) async {
    // Implementation would get viewers from local/remote
    return [];
  }

  @override
  Future<void> reactToStatus(String statusId, String userId, String emoji) async {
    try {
      // Save reaction locally first
      await _localDataSource.saveStatusReaction(statusId, userId, emoji);

      if (await _isOnline()) {
        try {
          await _remoteDataSource.reactToStatus(statusId, userId, emoji);
        } catch (e) {
          // Queue for offline processing
          await _offlineQueue.enqueue(
            operationType: OfflineOperationType.reactToStatus,
            messageId: statusId,
            chatId: userId,
            payload: {
              'statusId': statusId,
              'userId': userId,
              'emoji': emoji,
            },
            priority: 5,
          );
          throw e;
        }
      } else {
        // Queue for offline processing
        await _offlineQueue.enqueue(
          operationType: OfflineOperationType.reactToStatus,
          messageId: statusId,
          chatId: userId,
          payload: {
            'statusId': statusId,
            'userId': userId,
            'emoji': emoji,
          },
          priority: 5,
        );
      }
    } catch (e) {
      throw Exception('Failed to react to status: $e');
    }
  }

  @override
  Future<void> removeReaction(String statusId, String userId) async {
    try {
      // Remove reaction locally first
      await _localDataSource.removeStatusReaction(statusId, userId);

      if (await _isOnline()) {
        try {
          await _remoteDataSource.removeReaction(statusId, userId);
        } catch (e) {
          // For reaction removal, we could queue it but it's less critical
          AppLogging.logError('Failed to remove reaction remotely: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to remove reaction: $e');
    }
  }

  @override
  Future<List<StatusReaction>> getStatusReactions(String statusId) async {
    // Implementation would get reactions from local/remote
    return [];
  }

  @override
  Future<String> replyToStatus({
    required String statusId,
    required String statusOwnerId,
    required String senderId,
    required String replyText,
    File? mediaFile,
  }) async {
    try {
      // This would integrate with the chat system
      // For now, return a placeholder message ID
      final messageId = 'msg_${DateTime.now().millisecondsSinceEpoch}';

      // In real implementation:
      // 1. Create a private message in the chat system
      // 2. Link it to the status item
      // 3. Update reply count

      return messageId;
    } catch (e) {
      throw Exception('Failed to reply to status: $e');
    }
  }

  @override
  Future<void> updatePrivacySettings(String userId, StatusPrivacySettings settings) async {
    try {
      // Update locally first
      await _localDataSource.updatePrivacySettings(userId, settings);

      if (await _isOnline()) {
        try {
          await _remoteDataSource.updatePrivacySettings(userId, settings);
        } catch (e) {
          // Privacy settings are important, so we should queue this
          AppLogging.logError('Failed to update privacy settings remotely: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to update privacy settings: $e');
    }
  }

  @override
  Future<StatusPrivacySettings> getPrivacySettings(String userId) async {
    final collection = await _localDataSource.getOwnStatus(userId);
    return collection?.privacySettings ?? StatusPrivacySettings();
  }

  @override
  Future<int> syncStatuses(String userId) async {
    try {
      if (!await _isOnline()) return 0;

      final remoteCollections = await _remoteDataSource.getStatusCollections(userId);

      for (final collection in remoteCollections) {
        await _localDataSource.saveStatusCollection(collection);
      }

      return remoteCollections.length;
    } catch (e) {
      throw Exception('Failed to sync statuses: $e');
    }
  }

  @override
  Future<void> uploadPendingStatuses() async {
    try {
      if (!await _isOnline()) return;

      final pendingItems = await _localDataSource.getPendingUploads();

      for (final item in pendingItems) {
        try {
          if (item.localPath != null) {
            // Upload media first
            final mediaPath = 'status_media/${item.userId}/${item.id}/${item.localPath!.split('/').last}';
            final mediaUrl = await _remoteDataSource.uploadMedia(File(item.localPath!), mediaPath);

            final uploadedItem = item.copyWith(
              mediaUrl: mediaUrl,
              uploadStatus: StatusUploadStatus.uploaded,
            );

            await _remoteDataSource.createStatus(uploadedItem);
            await _localDataSource.saveStatusItem(uploadedItem);
          } else {
            // Text status
            await _remoteDataSource.createStatus(item);
            await _localDataSource.updateUploadStatus(item.id, StatusUploadStatus.uploaded);
          }
        } catch (e) {
          await _localDataSource.updateUploadStatus(item.id, StatusUploadStatus.failed);
          AppLogging.logError('Failed to upload status ${item.id}: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to upload pending statuses: $e');
    }
  }

  @override
  Future<List<String>> cleanExpiredStatuses() async {
    try {
      final expiredItems = await _localDataSource.getExpiredStatusItems();
      final expiredIds = expiredItems.map((item) => item.id).toList();

      await _localDataSource.cleanupExpiredStatuses();

      return expiredIds;
    } catch (e) {
      throw Exception('Failed to clean expired statuses: $e');
    }
  }

  @override
  Future<void> cleanupLocalCache({int ttlDays = 7}) async {
    try {
      await _localDataSource.cleanupExpiredStatuses();
    } catch (e) {
      throw Exception('Failed to cleanup local cache: $e');
    }
  }

  @override
  Future<void> retryUpload(String statusId) async {
    try {
      // Implementation would retry failed upload
      await _localDataSource.updateUploadStatus(statusId, StatusUploadStatus.pending);
      await uploadPendingStatuses();
    } catch (e) {
      throw Exception('Failed to retry upload: $e');
    }
  }

  @override
  Future<void> cancelUpload(String statusId) async {
    try {
      await _localDataSource.updateUploadStatus(statusId, StatusUploadStatus.failed);
    } catch (e) {
      throw Exception('Failed to cancel upload: $e');
    }
  }

  @override
  Stream<double> getUploadProgress(String statusId) {
    // Implementation would track upload progress
    return _remoteDataSource.getUploadProgress(statusId);
  }

  // Helper methods
  Future<bool> _isOnline() async {
    final connectivityResult = await _connectivity.checkConnectivity();
    return connectivityResult.contains(ConnectivityResult.mobile) || connectivityResult.contains(ConnectivityResult.wifi);
  }
}
