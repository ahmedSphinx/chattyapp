import 'dart:io';
import 'package:chattyapp/features/status/domain/entities/status_collection.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/domain/entities/status_privacy_settings.dart';

abstract class StatusEvent {}

// Loading events
class LoadStatusCollectionsRequested extends StatusEvent {}

class LoadOwnStatusRequested extends StatusEvent {}

class RefreshStatusesRequested extends StatusEvent {}

// Creation events
class CreateTextStatusRequested extends StatusEvent {
  final String text;
  final String backgroundColor;
  final String font;
  final StatusPrivacySettings privacySettings;

  CreateTextStatusRequested({
    required this.text,
    this.backgroundColor = '#FF5722',
    this.font = 'default',
    this.privacySettings = const StatusPrivacySettings(),
  });
}

class CreateMediaStatusRequested extends StatusEvent {
  final File mediaFile;
  final StatusType mediaType;
  final String? caption;
  final StatusPrivacySettings privacySettings;

  CreateMediaStatusRequested({
    required this.mediaFile,
    required this.mediaType,
    this.caption,
    this.privacySettings = const StatusPrivacySettings(),
  });
}

// Viewing events
class ViewStatusRequested extends StatusEvent {
  final String statusId;
  final String viewerId;

  ViewStatusRequested({
    required this.statusId,
    required this.viewerId,
  });
}

class MarkStatusViewedRequested extends StatusEvent {
  final String statusId;
  final String viewerId;

  MarkStatusViewedRequested({
    required this.statusId,
    required this.viewerId,
  });
}

// Reaction events
class ReactToStatusRequested extends StatusEvent {
  final String statusId;
  final String userId;
  final String emoji;

  ReactToStatusRequested({
    required this.statusId,
    required this.userId,
    required this.emoji,
  });
}

class RemoveStatusReactionRequested extends StatusEvent {
  final String statusId;
  final String userId;

  RemoveStatusReactionRequested({
    required this.statusId,
    required this.userId,
  });
}

// Reply events
class ReplyToStatusRequested extends StatusEvent {
  final String statusId;
  final String statusOwnerId;
  final String senderId;
  final String replyText;
  final File? mediaFile;

  ReplyToStatusRequested({
    required this.statusId,
    required this.statusOwnerId,
    required this.senderId,
    required this.replyText,
    this.mediaFile,
  });
}

// Management events
class DeleteStatusRequested extends StatusEvent {
  final String statusId;
  final String userId;

  DeleteStatusRequested({
    required this.statusId,
    required this.userId,
  });
}

class UpdateStatusPrivacyRequested extends StatusEvent {
  final String userId;
  final StatusPrivacySettings privacySettings;

  UpdateStatusPrivacyRequested({
    required this.userId,
    required this.privacySettings,
  });
}

// Upload events
class RetryFailedUploadRequested extends StatusEvent {
  final String statusId;

  RetryFailedUploadRequested({required this.statusId});
}

class CancelUploadRequested extends StatusEvent {
  final String statusId;

  CancelUploadRequested({required this.statusId});
}

// Sync events
class SyncStatusesRequested extends StatusEvent {}

class ProcessOfflineQueueRequested extends StatusEvent {}

// Cleanup events
class CleanExpiredStatusesRequested extends StatusEvent {}

// Real-time events
class StatusCollectionUpdated extends StatusEvent {
  final StatusCollection collection;

  StatusCollectionUpdated({required this.collection});
}

class StatusItemUpdated extends StatusEvent {
  final StatusItem item;

  StatusItemUpdated({required this.item});
}

class UploadProgressUpdated extends StatusEvent {
  final String statusId;
  final double progress;

  UploadProgressUpdated({
    required this.statusId,
    required this.progress,
  });
}
