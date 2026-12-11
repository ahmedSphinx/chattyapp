import 'dart:async';
import 'dart:collection';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a pending reaction operation
class PendingReaction {
  final String chatRoomId;
  final String messageId;
  final String emoji;
  final String userId;
  final DateTime timestamp;
  final bool isRemoval;

  PendingReaction({
    required this.chatRoomId,
    required this.messageId,
    required this.emoji,
    required this.userId,
    required this.timestamp,
    this.isRemoval = false,
  });

  String get key => '$chatRoomId:$messageId:$userId';
}

/// Cached reaction data for a message
class CachedReactions {
  final String messageId;
  final Map<String, Map<String, dynamic>> reactions;
  final DateTime cachedAt;
  final DateTime? expiresAt;

  CachedReactions({
    required this.messageId,
    required this.reactions,
    required this.cachedAt,
    this.expiresAt,
  });

  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// Get reaction count by emoji
  Map<String, int> get reactionCounts {
    final counts = <String, int>{};
    for (final reaction in reactions.values) {
      final emoji = reaction['emoji'] as String?;
      if (emoji != null) {
        counts[emoji] = (counts[emoji] ?? 0) + 1;
      }
    }
    return counts;
  }

  /// Get list of users who reacted with a specific emoji
  List<String> getUsersForEmoji(String emoji) {
    return reactions.entries.where((e) => e.value['emoji'] == emoji).map((e) => e.key).toList();
  }

  /// Check if a user has reacted
  bool hasUserReacted(String userId) => reactions.containsKey(userId);

  /// Get user's reaction emoji
  String? getUserReaction(String userId) => reactions[userId]?['emoji'] as String?;
}

/// Service for caching and batching reaction operations
/// Reduces Firestore reads/writes by:
/// 1. Caching reactions locally with TTL
/// 2. Batching multiple reaction updates
/// 3. Debouncing rapid reaction changes
class ReactionCacheService {
  final FirebaseFirestore _firestore;

  // Local cache: messageId -> CachedReactions
  final Map<String, CachedReactions> _cache = {};

  // Pending reactions queue for batching
  final Queue<PendingReaction> _pendingQueue = Queue();

  // Debounce timers per message to prevent rapid fire
  final Map<String, Timer> _debounceTimers = {};

  // Batch processing timer
  Timer? _batchTimer;

  // Configuration
  final Duration cacheTtl;
  final Duration batchInterval;
  final Duration debounceDelay;
  final int maxBatchSize;

  // Callbacks
  void Function(String messageId, Map<String, Map<String, dynamic>> reactions)? onReactionsUpdated;
  void Function(String error)? onError;

  ReactionCacheService({
    required FirebaseFirestore firestore,
    this.cacheTtl = const Duration(minutes: 5),
    this.batchInterval = const Duration(milliseconds: 500),
    this.debounceDelay = const Duration(milliseconds: 300),
    this.maxBatchSize = 10,
  }) : _firestore = firestore {
    _startBatchProcessor();
  }

  /// Start the batch processor timer
  void _startBatchProcessor() {
    _batchTimer?.cancel();
    _batchTimer = Timer.periodic(batchInterval, (_) => _processBatch());
  }

  /// Get reactions for a message (from cache or fetch)
  Future<CachedReactions?> getReactions(String chatRoomId, String messageId) async {
    // Check cache first
    final cached = _cache[messageId];
    if (cached != null && !cached.isExpired) {
      return cached;
    }

    // Fetch from Firestore
    try {
      final doc = await _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(messageId).get();

      if (!doc.exists) return null;

      final reactions = Map<String, Map<String, dynamic>>.from(
        (doc.data()?['reactions'] as Map<String, dynamic>?) ?? {},
      );

      final cachedReactions = CachedReactions(
        messageId: messageId,
        reactions: reactions,
        cachedAt: DateTime.now(),
        expiresAt: DateTime.now().add(cacheTtl),
      );

      _cache[messageId] = cachedReactions;
      return cachedReactions;
    } catch (e) {
      onError?.call('Failed to fetch reactions: $e');
      return null;
    }
  }

  /// Add or toggle a reaction (optimistic update + queued sync)
  Future<void> reactToMessage({
    required String chatRoomId,
    required String messageId,
    required String emoji,
    required String userId,
  }) async {
    // Cancel any pending debounce for this message
    _debounceTimers[messageId]?.cancel();

    // Optimistic local update
    _updateLocalCache(messageId, userId, emoji);

    // Debounce to prevent rapid changes
    _debounceTimers[messageId] = Timer(debounceDelay, () {
      _queueReaction(PendingReaction(
        chatRoomId: chatRoomId,
        messageId: messageId,
        emoji: emoji,
        userId: userId,
        timestamp: DateTime.now(),
      ));
    });
  }

  /// Remove a reaction
  Future<void> removeReaction({
    required String chatRoomId,
    required String messageId,
    required String userId,
  }) async {
    // Cancel any pending debounce
    _debounceTimers[messageId]?.cancel();

    // Optimistic local removal
    _removeFromLocalCache(messageId, userId);

    // Queue the removal
    _debounceTimers[messageId] = Timer(debounceDelay, () {
      _queueReaction(PendingReaction(
        chatRoomId: chatRoomId,
        messageId: messageId,
        emoji: '',
        userId: userId,
        timestamp: DateTime.now(),
        isRemoval: true,
      ));
    });
  }

  /// Update local cache optimistically
  void _updateLocalCache(String messageId, String userId, String emoji) {
    final cached = _cache[messageId];
    if (cached != null) {
      final newReactions = Map<String, Map<String, dynamic>>.from(cached.reactions);

      // Toggle: if same emoji, remove; otherwise add/change
      if (newReactions[userId]?['emoji'] == emoji) {
        newReactions.remove(userId);
      } else {
        newReactions[userId] = {
          'emoji': emoji,
          'timestamp': Timestamp.now(),
        };
      }

      _cache[messageId] = CachedReactions(
        messageId: messageId,
        reactions: newReactions,
        cachedAt: cached.cachedAt,
        expiresAt: cached.expiresAt,
      );

      onReactionsUpdated?.call(messageId, newReactions);
    }
  }

  /// Remove from local cache
  void _removeFromLocalCache(String messageId, String userId) {
    final cached = _cache[messageId];
    if (cached != null) {
      final newReactions = Map<String, Map<String, dynamic>>.from(cached.reactions);
      newReactions.remove(userId);

      _cache[messageId] = CachedReactions(
        messageId: messageId,
        reactions: newReactions,
        cachedAt: cached.cachedAt,
        expiresAt: cached.expiresAt,
      );

      onReactionsUpdated?.call(messageId, newReactions);
    }
  }

  /// Queue a reaction for batch processing
  void _queueReaction(PendingReaction reaction) {
    // Remove any existing pending reaction for same user+message
    _pendingQueue.removeWhere((r) => r.key == reaction.key);
    _pendingQueue.add(reaction);

    // Process immediately if queue is full
    if (_pendingQueue.length >= maxBatchSize) {
      _processBatch();
    }
  }

  /// Process pending reactions in batch
  Future<void> _processBatch() async {
    if (_pendingQueue.isEmpty) return;

    // Take up to maxBatchSize items
    final batch = <PendingReaction>[];
    while (batch.length < maxBatchSize && _pendingQueue.isNotEmpty) {
      batch.add(_pendingQueue.removeFirst());
    }

    // Group by chatRoomId for efficient batching
    final grouped = <String, List<PendingReaction>>{};
    for (final reaction in batch) {
      grouped.putIfAbsent(reaction.chatRoomId, () => []).add(reaction);
    }

    // Process each group
    for (final entry in grouped.entries) {
      await _processChatRoomBatch(entry.key, entry.value);
    }
  }

  /// Process reactions for a single chat room using Firestore batch
  Future<void> _processChatRoomBatch(String chatRoomId, List<PendingReaction> reactions) async {
    try {
      final batch = _firestore.batch();

      for (final reaction in reactions) {
        final docRef = _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(reaction.messageId);

        if (reaction.isRemoval) {
          batch.update(docRef, {
            'reactions.${reaction.userId}': FieldValue.delete(),
          });
        } else {
          batch.update(docRef, {
            'reactions.${reaction.userId}': {
              'emoji': reaction.emoji,
              'timestamp': Timestamp.fromDate(reaction.timestamp),
            },
          });
        }
      }

      await batch.commit();
    } catch (e) {
      onError?.call('Failed to sync reactions: $e');

      // Re-queue failed reactions for retry
      for (final reaction in reactions) {
        _pendingQueue.addFirst(reaction);
      }
    }
  }

  /// Invalidate cache for a message
  void invalidateCache(String messageId) {
    _cache.remove(messageId);
  }

  /// Clear all caches
  void clearCache() {
    _cache.clear();
  }

  /// Preload reactions for multiple messages (e.g., when loading a chat)
  Future<void> preloadReactions(String chatRoomId, List<String> messageIds) async {
    // Filter out already cached messages
    final toFetch = messageIds.where((id) {
      final cached = _cache[id];
      return cached == null || cached.isExpired;
    }).toList();

    if (toFetch.isEmpty) return;

    // Batch fetch (Firestore limits to 10 in whereIn)
    for (var i = 0; i < toFetch.length; i += 10) {
      final batchIds = toFetch.skip(i).take(10).toList();

      try {
        final snapshot = await _firestore.collection('chats').doc(chatRoomId).collection('messages').where(FieldPath.documentId, whereIn: batchIds).get();

        for (final doc in snapshot.docs) {
          final reactions = Map<String, Map<String, dynamic>>.from(
            (doc.data()['reactions'] as Map<String, dynamic>?) ?? {},
          );

          _cache[doc.id] = CachedReactions(
            messageId: doc.id,
            reactions: reactions,
            cachedAt: DateTime.now(),
            expiresAt: DateTime.now().add(cacheTtl),
          );
        }
      } catch (e) {
        onError?.call('Failed to preload reactions: $e');
      }
    }
  }

  /// Get pending reaction count (for debugging/monitoring)
  int get pendingCount => _pendingQueue.length;

  /// Get cache size
  int get cacheSize => _cache.length;

  /// Dispose resources
  void dispose() {
    _batchTimer?.cancel();
    for (final timer in _debounceTimers.values) {
      timer.cancel();
    }
    _debounceTimers.clear();
    _cache.clear();
    _pendingQueue.clear();
  }
}
