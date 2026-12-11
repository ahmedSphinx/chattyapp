import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/domain/repositories/status_repository.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_event.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_state.dart';

import '../../../../core/services/app_logging_service.dart';

class StatusBloc extends Bloc<StatusEvent, StatusState> {
  final StatusRepository _statusRepository;

  StatusBloc({required StatusRepository statusRepository})
      : _statusRepository = statusRepository,
        super(StatusInitial()) {
    // Loading events
    on<LoadStatusCollectionsRequested>(_onLoadStatusCollections);
    on<LoadOwnStatusRequested>(_onLoadOwnStatus);
    on<RefreshStatusesRequested>(_onRefreshStatuses);

    // Creation events
    on<CreateTextStatusRequested>(_onCreateTextStatus);
    on<CreateMediaStatusRequested>(_onCreateMediaStatus);

    // Viewing events
    on<ViewStatusRequested>(_onViewStatus);
    on<MarkStatusViewedRequested>(_onMarkStatusViewed);

    // Reaction events
    on<ReactToStatusRequested>(_onReactToStatus);
    on<RemoveStatusReactionRequested>(_onRemoveStatusReaction);

    // Reply events
    on<ReplyToStatusRequested>(_onReplyToStatus);

    // Management events
    on<DeleteStatusRequested>(_onDeleteStatus);
    on<UpdateStatusPrivacyRequested>(_onUpdateStatusPrivacy);

    // Upload events
    on<RetryFailedUploadRequested>(_onRetryFailedUpload);
    on<CancelUploadRequested>(_onCancelUpload);

    // Sync events
    on<SyncStatusesRequested>(_onSyncStatuses);
    on<ProcessOfflineQueueRequested>(_onProcessOfflineQueue);

    // Cleanup events
    on<CleanExpiredStatusesRequested>(_onCleanExpiredStatuses);

    // Real-time events
    on<StatusCollectionUpdated>(_onStatusCollectionUpdated);
    on<StatusItemUpdated>(_onStatusItemUpdated);
    on<UploadProgressUpdated>(_onUploadProgressUpdated);
  }

  Future<void> _onLoadStatusCollections(
    LoadStatusCollectionsRequested event,
    Emitter<StatusState> emit,
  ) async {
    emit(StatusLoading());
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        emit(StatusError(message: 'User not authenticated'));
        return;
      }

      AppLogging.logInfo('Loading status collections for user: ${currentUser.uid}');
      final collections = await _statusRepository.getStatusCollections(currentUser.uid);
      final ownStatus = await _statusRepository.getOwnStatus(currentUser.uid);

      emit(StatusLoaded(
        collections: collections,
        ownStatus: ownStatus,
      ));
    } catch (e) {
      AppLogging.logError('Failed to load status collections: $e');
      emit(StatusError(message: 'Failed to load status collections: $e'));
    }
  }

  Future<void> _onLoadOwnStatus(
    LoadOwnStatusRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        emit(StatusError(message: 'User not authenticated'));
        return;
      }

      AppLogging.logInfo('Loading own status for user: ${currentUser.uid}');
      final ownStatus = await _statusRepository.getOwnStatus(currentUser.uid);

      if (state is StatusLoaded) {
        final currentState = state as StatusLoaded;
        emit(currentState.copyWith(ownStatus: ownStatus));
      } else {
        emit(StatusLoaded(collections: [], ownStatus: ownStatus));
      }
    } catch (e) {
      AppLogging.logError('Failed to load own status: $e');
      emit(StatusError(message: 'Failed to load own status: $e'));
    }
  }

  Future<void> _onRefreshStatuses(
    RefreshStatusesRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
      await _statusRepository.syncStatuses(currentUserId);
      add(LoadStatusCollectionsRequested());
    } catch (e) {
      emit(StatusError(message: 'Failed to refresh statuses: $e'));
    }
  }

  Future<void> _onCreateTextStatus(
    CreateTextStatusRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      final statusId = generateStatusItemId();

      emit(StatusCreating(
        statusId: statusId,
        type: StatusType.text,
      ));

      final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

      final item = await _statusRepository.createTextStatus(
        userId: currentUserId,
        text: event.text,
        backgroundColor: event.backgroundColor,
        font: event.font,
        privacySettings: event.privacySettings,
      );

      emit(StatusCreated(item: item));
    } catch (e) {
      emit(StatusError(message: 'Failed to create text status: $e'));
    }
  }

  Future<void> _onCreateMediaStatus(
    CreateMediaStatusRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      final statusId = generateStatusItemId();

      emit(StatusCreating(
        statusId: statusId,
        type: event.mediaType,
      ));

      final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

      final item = await _statusRepository.createMediaStatus(
        userId: currentUserId,
        mediaFile: event.mediaFile,
        mediaType: event.mediaType,
        caption: event.caption,
        privacySettings: event.privacySettings,
      );

      emit(StatusCreated(item: item));

      // Simulate upload progress
      await _simulateUploadProgress(statusId, emit);
    } catch (e) {
      emit(StatusError(
        message: 'Failed to create media status: $e',
        canRetry: true,
      ));
    }
  }

  Future<void> _simulateUploadProgress(
    String statusId,
    Emitter<StatusState> emit,
  ) async {
    for (double progress = 0.1; progress <= 1.0; progress += 0.1) {
      await Future.delayed(Duration(milliseconds: 500));
      emit(StatusUploading(statusId: statusId, progress: progress));
    }

    emit(StatusUploadCompleted(
      statusId: statusId,
      mediaUrl: 'https://example.com/media/$statusId',
    ));
  }

  Future<void> _onViewStatus(
    ViewStatusRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      await _statusRepository.markStatusViewed(
        event.statusId,
        event.viewerId,
      );
    } catch (e) {
      emit(StatusError(message: 'Failed to view status: $e'));
    }
  }

  Future<void> _onMarkStatusViewed(
    MarkStatusViewedRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      await _statusRepository.markStatusViewed(
        event.statusId,
        event.viewerId,
      );
    } catch (e) {
      // Non-critical error, don't emit error state
      AppLogging.logError('Failed to mark status as viewed: $e');
    }
  }

  Future<void> _onReactToStatus(
    ReactToStatusRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      emit(StatusReacting(
        statusId: event.statusId,
        emoji: event.emoji,
      ));

      await _statusRepository.reactToStatus(
        event.statusId,
        event.userId,
        event.emoji,
      );

      emit(StatusReactionAdded(
        statusId: event.statusId,
        userId: event.userId,
        emoji: event.emoji,
      ));
    } catch (e) {
      emit(StatusError(
        message: 'Failed to react to status: $e',
        statusId: event.statusId,
        canRetry: true,
      ));
    }
  }

  Future<void> _onRemoveStatusReaction(
    RemoveStatusReactionRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      await _statusRepository.removeReaction(
        event.statusId,
        event.userId,
      );
    } catch (e) {
      emit(StatusError(
        message: 'Failed to remove reaction: $e',
        statusId: event.statusId,
      ));
    }
  }

  Future<void> _onReplyToStatus(
    ReplyToStatusRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      emit(StatusReplying(
        statusId: event.statusId,
        statusOwnerId: event.statusOwnerId,
      ));

      final messageId = await _statusRepository.replyToStatus(
        statusId: event.statusId,
        statusOwnerId: event.statusOwnerId,
        senderId: event.senderId,
        replyText: event.replyText,
        mediaFile: event.mediaFile,
      );

      emit(StatusReplySent(
        statusId: event.statusId,
        messageId: messageId,
      ));
    } catch (e) {
      emit(StatusError(
        message: 'Failed to reply to status: $e',
        statusId: event.statusId,
        canRetry: true,
      ));
    }
  }

  Future<void> _onDeleteStatus(
    DeleteStatusRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      emit(StatusDeleting(statusId: event.statusId));

      await _statusRepository.deleteStatus(
        event.statusId,
        event.userId,
      );

      emit(StatusDeleted(statusId: event.statusId));
    } catch (e) {
      emit(StatusError(
        message: 'Failed to delete status: $e',
        statusId: event.statusId,
        canRetry: true,
      ));
    }
  }

  Future<void> _onUpdateStatusPrivacy(
    UpdateStatusPrivacyRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      await _statusRepository.updatePrivacySettings(
        event.userId,
        event.privacySettings,
      );

      emit(StatusPrivacyUpdated(
        userId: event.userId,
        privacySettings: event.privacySettings,
      ));
    } catch (e) {
      emit(StatusError(
        message: 'Failed to update privacy settings: $e',
        canRetry: true,
      ));
    }
  }

  Future<void> _onRetryFailedUpload(
    RetryFailedUploadRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      await _statusRepository.retryUpload(event.statusId);

      emit(StatusUploading(statusId: event.statusId, progress: 0.0));
      await _simulateUploadProgress(event.statusId, emit);
    } catch (e) {
      emit(StatusUploadFailed(
        statusId: event.statusId,
        error: e.toString(),
        canRetry: false,
      ));
    }
  }

  Future<void> _onCancelUpload(
    CancelUploadRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      await _statusRepository.cancelUpload(event.statusId);
    } catch (e) {
      emit(StatusError(
        message: 'Failed to cancel upload: $e',
        statusId: event.statusId,
      ));
    }
  }

  Future<void> _onSyncStatuses(
    SyncStatusesRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      emit(StatusSyncing());

      final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
      final syncedCount = await _statusRepository.syncStatuses(currentUserId);

      emit(StatusSynced(
        syncedCount: syncedCount,
        syncedAt: DateTime.now(),
      ));
    } catch (e) {
      emit(StatusError(message: 'Failed to sync statuses: $e'));
    }
  }

  Future<void> _onProcessOfflineQueue(
    ProcessOfflineQueueRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      await _statusRepository.uploadPendingStatuses();
    } catch (e) {
      emit(StatusError(message: 'Failed to process offline queue: $e'));
    }
  }

  Future<void> _onCleanExpiredStatuses(
    CleanExpiredStatusesRequested event,
    Emitter<StatusState> emit,
  ) async {
    try {
      final expiredIds = await _statusRepository.cleanExpiredStatuses();

      if (expiredIds.isNotEmpty) {
        emit(StatusExpired(expiredStatusIds: expiredIds));
      }
    } catch (e) {
      emit(StatusError(message: 'Failed to clean expired statuses: $e'));
    }
  }

  Future<void> _onStatusCollectionUpdated(
    StatusCollectionUpdated event,
    Emitter<StatusState> emit,
  ) async {
    if (state is StatusLoaded) {
      final currentState = state as StatusLoaded;
      final updatedCollections = currentState.collections.map((collection) {
        return collection.userId == event.collection.userId ? event.collection : collection;
      }).toList();

      emit(currentState.copyWith(collections: updatedCollections));
    }
  }

  Future<void> _onStatusItemUpdated(
    StatusItemUpdated event,
    Emitter<StatusState> emit,
  ) async {
    if (state is StatusLoaded) {
      final currentState = state as StatusLoaded;
      final updatedCollections = currentState.collections.map((collection) {
        final updatedItems = collection.items.map((item) {
          return item.id == event.item.id ? event.item : item;
        }).toList();
        return collection.copyWith(items: updatedItems);
      }).toList();

      emit(currentState.copyWith(collections: updatedCollections));
    }
  }

  Future<void> _onUploadProgressUpdated(
    UploadProgressUpdated event,
    Emitter<StatusState> emit,
  ) async {
    if (state is StatusLoaded) {
      final currentState = state as StatusLoaded;
      final updatedProgress = Map<String, double>.from(currentState.uploadProgress);
      updatedProgress[event.statusId] = event.progress;

      emit(currentState.copyWith(uploadProgress: updatedProgress));
    }
  }

  @override
  Future<void> close() {
    // Cancel any ongoing operations and subscriptions
    return super.close();
  }
}
