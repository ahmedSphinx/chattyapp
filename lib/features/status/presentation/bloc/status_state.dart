import 'package:chattyapp/features/status/domain/entities/status_collection.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/domain/entities/status_privacy_settings.dart';

abstract class StatusState {}

class StatusInitial extends StatusState {}

class StatusLoading extends StatusState {}

class StatusLoaded extends StatusState {
  final List<StatusCollection> collections;
  final StatusCollection? ownStatus;
  final Map<String, double> uploadProgress; // statusId -> progress

  StatusLoaded({
    required this.collections,
    this.ownStatus,
    this.uploadProgress = const {},
  });

  StatusLoaded copyWith({
    List<StatusCollection>? collections,
    StatusCollection? ownStatus,
    Map<String, double>? uploadProgress,
  }) {
    return StatusLoaded(
      collections: collections ?? this.collections,
      ownStatus: ownStatus ?? this.ownStatus,
      uploadProgress: uploadProgress ?? this.uploadProgress,
    );
  }

  /// Get total unseen count across all collections
  int get totalUnseenCount {
    return collections.fold(0, (sum, collection) => sum + collection.unseenCount);
  }

  /// Check if any status is currently uploading
  bool get hasUploading {
    return uploadProgress.values.any((progress) => progress < 1.0 && progress > 0.0);
  }

  /// Get collections with unseen statuses
  List<StatusCollection> get collectionsWithUnseen {
    return collections.where((collection) => collection.hasUnseen).toList();
  }

  /// Get collections sorted by last update (most recent first)
  List<StatusCollection> get sortedCollections {
    final sorted = [...collections];
    sorted.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
    return sorted;
  }
}

class StatusCreating extends StatusState {
  final String? statusId;
  final StatusType type;
  final double progress;

  StatusCreating({
    this.statusId,
    required this.type,
    this.progress = 0.0,
  });
}

class StatusCreated extends StatusState {
  final StatusItem item;

  StatusCreated({required this.item});
}

class StatusViewing extends StatusState {
  final StatusCollection collection;
  final int currentIndex;

  StatusViewing({
    required this.collection,
    this.currentIndex = 0,
  });

  StatusViewing copyWith({
    StatusCollection? collection,
    int? currentIndex,
  }) {
    return StatusViewing(
      collection: collection ?? this.collection,
      currentIndex: currentIndex ?? this.currentIndex,
    );
  }

  /// Get current status item being viewed
  StatusItem? get currentItem {
    final activeItems = collection.activeItems;
    if (currentIndex >= 0 && currentIndex < activeItems.length) {
      return activeItems[currentIndex];
    }
    return null;
  }

  /// Check if there's a next item
  bool get hasNext => currentIndex < collection.activeItems.length - 1;

  /// Check if there's a previous item
  bool get hasPrevious => currentIndex > 0;
}

class StatusReacting extends StatusState {
  final String statusId;
  final String emoji;

  StatusReacting({
    required this.statusId,
    required this.emoji,
  });
}

class StatusReactionAdded extends StatusState {
  final String statusId;
  final String userId;
  final String emoji;

  StatusReactionAdded({
    required this.statusId,
    required this.userId,
    required this.emoji,
  });
}

class StatusReplying extends StatusState {
  final String statusId;
  final String statusOwnerId;

  StatusReplying({
    required this.statusId,
    required this.statusOwnerId,
  });
}

class StatusReplySent extends StatusState {
  final String statusId;
  final String messageId;

  StatusReplySent({
    required this.statusId,
    required this.messageId,
  });
}

class StatusDeleting extends StatusState {
  final String statusId;

  StatusDeleting({required this.statusId});
}

class StatusDeleted extends StatusState {
  final String statusId;

  StatusDeleted({required this.statusId});
}

class StatusUploading extends StatusState {
  final String statusId;
  final double progress;
  final String? error;

  StatusUploading({
    required this.statusId,
    required this.progress,
    this.error,
  });
}

class StatusUploadCompleted extends StatusState {
  final String statusId;
  final String mediaUrl;

  StatusUploadCompleted({
    required this.statusId,
    required this.mediaUrl,
  });
}

class StatusUploadFailed extends StatusState {
  final String statusId;
  final String error;
  final bool canRetry;

  StatusUploadFailed({
    required this.statusId,
    required this.error,
    this.canRetry = true,
  });
}

class StatusSyncing extends StatusState {}

class StatusSynced extends StatusState {
  final int syncedCount;
  final DateTime syncedAt;

  StatusSynced({
    required this.syncedCount,
    required this.syncedAt,
  });
}

class StatusError extends StatusState {
  final String message;
  final String? statusId;
  final bool canRetry;

  StatusError({
    required this.message,
    this.statusId,
    this.canRetry = false,
  });
}

class StatusPrivacyUpdated extends StatusState {
  final String userId;
  final StatusPrivacySettings privacySettings;

  StatusPrivacyUpdated({
    required this.userId,
    required this.privacySettings,
  });
}

class StatusExpired extends StatusState {
  final List<String> expiredStatusIds;

  StatusExpired({required this.expiredStatusIds});
}

class StatusOfflineQueued extends StatusState {
  final String operationType;
  final String statusId;

  StatusOfflineQueued({
    required this.operationType,
    required this.statusId,
  });
}
