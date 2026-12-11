import 'dart:io';
import 'package:chattyapp/features/status/domain/entities/status_collection.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/domain/entities/status_privacy_settings.dart';

abstract class StatusRepository {
  // Status Collection Operations
  Future<List<StatusCollection>> getStatusCollections(String userId);
  Future<StatusCollection?> getOwnStatus(String userId);
  Future<StatusCollection?> getStatusCollection(String userId);

  // Status Item Operations
  Future<StatusItem> createTextStatus({
    required String userId,
    required String text,
    String backgroundColor = '#FF5722',
    String font = 'default',
    StatusPrivacySettings privacySettings = const StatusPrivacySettings(),
  });

  Future<StatusItem> createMediaStatus({
    required String userId,
    required File mediaFile,
    required StatusType mediaType,
    String? caption,
    StatusPrivacySettings privacySettings = const StatusPrivacySettings(),
  });

  Future<void> deleteStatus(String statusId, String userId);
  Future<StatusItem?> getStatusItem(String statusId);
  Future<List<StatusItem>> getStatusItems(String userId);

  // View Tracking
  Future<void> markStatusViewed(String statusId, String viewerId, {String? deviceId});
  Future<List<StatusViewer>> getStatusViewers(String statusId, String requesterId);

  // Reactions
  Future<void> reactToStatus(String statusId, String userId, String emoji);
  Future<void> removeReaction(String statusId, String userId);
  Future<List<StatusReaction>> getStatusReactions(String statusId);

  // Replies
  Future<String> replyToStatus({
    required String statusId,
    required String statusOwnerId,
    required String senderId,
    required String replyText,
    File? mediaFile,
  });

  // Privacy Settings
  Future<void> updatePrivacySettings(String userId, StatusPrivacySettings settings);
  Future<StatusPrivacySettings> getPrivacySettings(String userId);

  // Sync Operations
  Future<int> syncStatuses(String userId);
  Future<void> uploadPendingStatuses();

  // Cleanup Operations
  Future<List<String>> cleanExpiredStatuses();
  Future<void> cleanupLocalCache({int ttlDays = 7});

  // Upload Operations
  Future<void> retryUpload(String statusId);
  Future<void> cancelUpload(String statusId);
  Stream<double> getUploadProgress(String statusId);
}
