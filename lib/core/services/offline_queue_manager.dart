import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:chattyapp/core/database/local_database_service.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'app_logging_service.dart';

/// Operation types for the offline queue
enum OfflineOperationType {
  sendMessage,
  sendMediaMessage,
  editMessage,
  deleteMessage,
  reactToMessage,
  markAsRead,
  markAsDelivered,

  // Status operations
  createStatus,
  uploadStatusMedia,
  viewStatus,
  reactToStatus,
  replyToStatus,
  deleteStatus,
}

/// Represents an item in the offline queue
class OfflineQueueItem {
  final String id;
  final OfflineOperationType operationType;
  final String messageId;
  final String chatId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int retryCount;
  final DateTime? lastRetryAt;
  final int priority; // Higher = more important

  OfflineQueueItem({
    required this.id,
    required this.operationType,
    required this.messageId,
    required this.chatId,
    required this.payload,
    required this.createdAt,
    this.retryCount = 0,
    this.lastRetryAt,
    this.priority = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'operationType': operationType.name,
      'messageId': messageId,
      'chatId': chatId,
      'payload': jsonEncode(payload),
      'createdAt': createdAt.millisecondsSinceEpoch,
      'retryCount': retryCount,
      'lastRetryAt': lastRetryAt?.millisecondsSinceEpoch,
      'priority': priority,
    };
  }

  factory OfflineQueueItem.fromMap(Map<String, dynamic> map) {
    return OfflineQueueItem(
      id: map['id'] as String,
      operationType: OfflineOperationType.values.firstWhere(
        (e) => e.name == map['operationType'],
        orElse: () => OfflineOperationType.sendMessage,
      ),
      messageId: map['messageId'] as String,
      chatId: map['chatId'] as String,
      payload: jsonDecode(map['payload'] as String) as Map<String, dynamic>,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      retryCount: map['retryCount'] as int? ?? 0,
      lastRetryAt: map['lastRetryAt'] != null ? DateTime.fromMillisecondsSinceEpoch(map['lastRetryAt'] as int) : null,
      priority: map['priority'] as int? ?? 0,
    );
  }

  OfflineQueueItem copyWith({
    int? retryCount,
    DateTime? lastRetryAt,
    int? priority,
  }) {
    return OfflineQueueItem(
      id: id,
      operationType: operationType,
      messageId: messageId,
      chatId: chatId,
      payload: payload,
      createdAt: createdAt,
      retryCount: retryCount ?? this.retryCount,
      lastRetryAt: lastRetryAt ?? this.lastRetryAt,
      priority: priority ?? this.priority,
    );
  }

  /// Calculate backoff delay based on retry count
  /// Uses exponential backoff: 2^retryCount seconds, capped at 5 minutes
  Duration get backoffDelay {
    final seconds = min(pow(2, retryCount).toInt(), 300);
    return Duration(seconds: seconds);
  }

  /// Check if enough time has passed since last retry
  bool get canRetryNow {
    if (lastRetryAt == null) return true;
    return DateTime.now().difference(lastRetryAt!) >= backoffDelay;
  }

  /// Check if max retries exceeded (5 retries max)
  bool get maxRetriesExceeded => retryCount >= 5;
}

/// Manages offline message queue with retry logic, deduplication, and priority
class OfflineQueueManager {
  final LocalDatabaseService _databaseService;
  final Connectivity _connectivity;
  final Uuid _uuid = const Uuid();

  StreamSubscription? _connectivitySubscription;
  Timer? _retryTimer;
  bool _isProcessing = false;

  // Callbacks for processing queue items
  Future<bool> Function(OfflineQueueItem item)? onProcessItem;

  OfflineQueueManager({
    required LocalDatabaseService databaseService,
    required Connectivity connectivity,
  })  : _databaseService = databaseService,
        _connectivity = connectivity {
    _startListening();
  }

  void _startListening() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((result) {
      if (result.contains(ConnectivityResult.mobile) || result.contains(ConnectivityResult.wifi)) {
        // Network restored, process queue
        processQueue();
      }
    });

    // Also start periodic retry timer (every 30 seconds)
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      processQueue();
    });
  }

  /// Add an item to the offline queue
  /// Returns the queue item ID
  Future<String> enqueue({
    required OfflineOperationType operationType,
    required String messageId,
    required String chatId,
    required Map<String, dynamic> payload,
    int priority = 0,
  }) async {
    final db = await _databaseService.database;

    // Check for duplicate using clientMessageId (idempotency)
    final clientMessageId = payload['clientMessageId'] as String?;
    if (clientMessageId != null) {
      final existing = await db.query(
        'offline_queue',
        where: 'messageId = ? AND operationType = ?',
        whereArgs: [clientMessageId, operationType.name],
      );
      if (existing.isNotEmpty) {
        // Already queued, return existing ID
        return existing.first['id'] as String;
      }
    }

    final item = OfflineQueueItem(
      id: _uuid.v4(),
      operationType: operationType,
      messageId: messageId,
      chatId: chatId,
      payload: payload,
      createdAt: DateTime.now(),
      priority: priority,
    );

    await db.insert(
      'offline_queue',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Try to process immediately if online
    processQueue();

    return item.id;
  }

  /// Remove an item from the queue
  Future<void> dequeue(String itemId) async {
    final db = await _databaseService.database;
    await db.delete(
      'offline_queue',
      where: 'id = ?',
      whereArgs: [itemId],
    );
  }

  /// Remove all items for a specific message
  Future<void> dequeueByMessageId(String messageId) async {
    final db = await _databaseService.database;
    await db.delete(
      'offline_queue',
      where: 'messageId = ?',
      whereArgs: [messageId],
    );
  }

  /// Get all pending items, ordered by priority and creation time
  Future<List<OfflineQueueItem>> getPendingItems() async {
    final db = await _databaseService.database;
    final maps = await db.query(
      'offline_queue',
      orderBy: 'priority DESC, createdAt ASC',
    );
    return maps.map((m) => OfflineQueueItem.fromMap(m)).toList();
  }

  /// Get count of pending items
  Future<int> getPendingCount() async {
    final db = await _databaseService.database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM offline_queue');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Process the queue - called when network is available
  Future<void> processQueue() async {
    if (_isProcessing) return;
    if (onProcessItem == null) return;

    // Check connectivity
    final connectivityResult = await _connectivity.checkConnectivity();
    if (!connectivityResult.contains(ConnectivityResult.mobile) && !connectivityResult.contains(ConnectivityResult.wifi)) {
      return;
    }

    _isProcessing = true;

    try {
      final items = await getPendingItems();

      for (final item in items) {
        // Skip if max retries exceeded
        if (item.maxRetriesExceeded) {
          // Mark as permanently failed and remove from queue
          await _markAsFailed(item);
          await dequeue(item.id);
          continue;
        }

        // Skip if backoff not elapsed
        if (!item.canRetryNow) {
          continue;
        }

        try {
          final success = await onProcessItem!(item);
          if (success) {
            await dequeue(item.id);
          } else {
            await _incrementRetry(item);
          }
        } catch (e) {
          AppLogging.logError('Error processing queue item ${item.id}: $e');
          await _incrementRetry(item);
        }
      }
    } finally {
      _isProcessing = false;
    }
  }

  /// Increment retry count for an item
  Future<void> _incrementRetry(OfflineQueueItem item) async {
    final db = await _databaseService.database;
    await db.update(
      'offline_queue',
      {
        'retryCount': item.retryCount + 1,
        'lastRetryAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// Mark a message as permanently failed
  Future<void> _markAsFailed(OfflineQueueItem item) async {
    final db = await _databaseService.database;
    await db.update(
      'messages',
      {'status': MessageStatus.failed.name},
      where: 'id = ?',
      whereArgs: [item.messageId],
    );
  }

  /// Clear all items from the queue
  Future<void> clearQueue() async {
    final db = await _databaseService.database;
    await db.delete('offline_queue');
  }

  /// Dispose resources
  void dispose() {
    _connectivitySubscription?.cancel();
    _retryTimer?.cancel();
  }
}
