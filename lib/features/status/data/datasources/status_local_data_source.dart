import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:chattyapp/core/database/local_database_service.dart';
import 'package:chattyapp/features/status/domain/entities/status_collection.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/domain/entities/status_privacy_settings.dart';

abstract class StatusLocalDataSource {
  Future<List<StatusCollection>> getStatusCollections();
  Future<StatusCollection?> getOwnStatus(String userId);
  Future<StatusCollection?> getStatusCollection(String userId);
  Future<void> saveStatusCollection(StatusCollection collection);
  Future<void> saveStatusItem(StatusItem item);
  Future<void> deleteStatusItem(String statusId);
  Future<List<StatusItem>> getExpiredStatusItems();
  Future<void> markStatusViewed(String statusId, String viewerId);
  Future<void> saveStatusReaction(String statusId, String userId, String emoji);
  Future<void> removeStatusReaction(String statusId, String userId);
  Future<void> updatePrivacySettings(String userId, StatusPrivacySettings settings);
  Future<void> cleanupExpiredStatuses();
  Future<List<StatusItem>> getPendingUploads();
  Future<void> updateUploadStatus(String statusId, StatusUploadStatus status, {double? progress});
}

class StatusLocalDataSourceImpl implements StatusLocalDataSource {
  final LocalDatabaseService _databaseService;

  StatusLocalDataSourceImpl(this._databaseService);

  @override
  Future<List<StatusCollection>> getStatusCollections() async {
    final db = await _databaseService.database;

    final collections = await db.query(
      'status_collections',
      where: 'isOwn = 0',
      orderBy: 'lastUpdated DESC',
    );

    final result = <StatusCollection>[];

    for (final collectionData in collections) {
      final items = await _getStatusItemsForUser(collectionData['userId'] as String);
      final activeItems = items.where((item) => !item.isExpired).toList();

      if (activeItems.isNotEmpty) {
        result.add(StatusCollection.fromMap({
          ...collectionData,
          'items': activeItems.map((item) => item.toMap()).toList(),
        }));
      }
    }

    return result;
  }

  @override
  Future<StatusCollection?> getOwnStatus(String userId) async {
    final db = await _databaseService.database;

    final collections = await db.query(
      'status_collections',
      where: 'userId = ? AND isOwn = 1',
      whereArgs: [userId],
    );

    if (collections.isEmpty) return null;

    final collectionData = collections.first;
    final items = await _getStatusItemsForUser(userId);

    return StatusCollection.fromMap({
      ...collectionData,
      'items': items.map((item) => item.toMap()).toList(),
    });
  }

  @override
  Future<StatusCollection?> getStatusCollection(String userId) async {
    final db = await _databaseService.database;

    final collections = await db.query(
      'status_collections',
      where: 'userId = ?',
      whereArgs: [userId],
    );

    if (collections.isEmpty) return null;

    final collectionData = collections.first;
    final items = await _getStatusItemsForUser(userId);

    return StatusCollection.fromMap({
      ...collectionData,
      'items': items.map((item) => item.toMap()).toList(),
    });
  }

  @override
  Future<void> saveStatusCollection(StatusCollection collection) async {
    final db = await _databaseService.database;

    await db.insert(
      'status_collections',
      {
        'userId': collection.userId,
        'userName': collection.userName,
        'userProfilePic': collection.userProfilePic,
        'lastUpdated': collection.lastUpdated.millisecondsSinceEpoch,
        'totalItems': collection.totalItems,
        'unseenCount': collection.unseenCount,
        'privacySettings': jsonEncode(collection.privacySettings.toMap()),
        'lastSyncedAt': collection.lastSyncedAt?.millisecondsSinceEpoch,
        'isOwn': collection.isOwn ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Save status items
    for (final item in collection.items) {
      await saveStatusItem(item);
    }
  }

  @override
  Future<void> saveStatusItem(StatusItem item) async {
    final db = await _databaseService.database;

    await db.insert(
      'status_items',
      {
        'id': item.id,
        'userId': item.userId,
        'type': item.type.name,
        'content': item.textContent != null ? jsonEncode(item.textContent!.toMap()) : null,
        'mediaUrl': item.mediaUrl,
        'localPath': item.localPath,
        'thumbnailUrl': item.thumbnailUrl,
        'localThumbnailPath': item.localThumbnailPath,
        'caption': item.caption,
        'duration': item.duration,
        'createdAt': item.createdAt.millisecondsSinceEpoch,
        'expiresAt': item.expiresAt.millisecondsSinceEpoch,
        'viewCount': item.viewCount,
        'reactionCount': item.reactionCount,
        'replyCount': item.replyCount,
        'isViewed': item.isViewed ? 1 : 0,
        'isMine': item.isMine ? 1 : 0,
        'uploadStatus': item.uploadStatus.name,
        'uploadProgress': item.uploadProgress,
        'uploadSessionId': item.uploadSessionId,
        'retryCount': item.retryCount,
        'lastRetryAt': item.lastRetryAt?.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Save viewers
    for (final viewer in item.viewers) {
      await db.insert(
        'status_viewers',
        {
          'statusItemId': item.id,
          'viewerId': viewer.userId,
          'viewedAt': viewer.viewedAt.millisecondsSinceEpoch,
          'deviceId': viewer.deviceId,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    // Save reactions
    for (final reaction in item.reactions) {
      await db.insert(
        'status_reactions',
        {
          'statusItemId': item.id,
          'userId': reaction.userId,
          'emoji': reaction.emoji,
          'reactedAt': reaction.reactedAt.millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  @override
  Future<void> deleteStatusItem(String statusId) async {
    final db = await _databaseService.database;

    await db.transaction((txn) async {
      // Delete status item
      await txn.delete(
        'status_items',
        where: 'id = ?',
        whereArgs: [statusId],
      );

      // Delete related data
      await txn.delete(
        'status_viewers',
        where: 'statusItemId = ?',
        whereArgs: [statusId],
      );

      await txn.delete(
        'status_reactions',
        where: 'statusItemId = ?',
        whereArgs: [statusId],
      );

      await txn.delete(
        'status_replies',
        where: 'statusItemId = ?',
        whereArgs: [statusId],
      );
    });
  }

  @override
  Future<List<StatusItem>> getExpiredStatusItems() async {
    final db = await _databaseService.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    final items = await db.query(
      'status_items',
      where: 'expiresAt < ?',
      whereArgs: [now],
    );

    return items.map((item) => _statusItemFromMap(item)).toList();
  }

  @override
  Future<void> markStatusViewed(String statusId, String viewerId) async {
    final db = await _databaseService.database;

    await db.insert(
      'status_viewers',
      {
        'statusItemId': statusId,
        'viewerId': viewerId,
        'viewedAt': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Update status item as viewed for this user
    await db.update(
      'status_items',
      {'isViewed': 1},
      where: 'id = ?',
      whereArgs: [statusId],
    );
  }

  @override
  Future<void> saveStatusReaction(String statusId, String userId, String emoji) async {
    final db = await _databaseService.database;

    await db.insert(
      'status_reactions',
      {
        'statusItemId': statusId,
        'userId': userId,
        'emoji': emoji,
        'reactedAt': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> removeStatusReaction(String statusId, String userId) async {
    final db = await _databaseService.database;

    await db.delete(
      'status_reactions',
      where: 'statusItemId = ? AND userId = ?',
      whereArgs: [statusId, userId],
    );
  }

  @override
  Future<void> updatePrivacySettings(String userId, StatusPrivacySettings settings) async {
    final db = await _databaseService.database;

    await db.update(
      'status_collections',
      {'privacySettings': jsonEncode(settings.toMap())},
      where: 'userId = ?',
      whereArgs: [userId],
    );
  }

  @override
  Future<void> cleanupExpiredStatuses() async {
    final expiredItems = await getExpiredStatusItems();

    for (final item in expiredItems) {
      await deleteStatusItem(item.id);
    }
  }

  @override
  Future<List<StatusItem>> getPendingUploads() async {
    final db = await _databaseService.database;

    final items = await db.query(
      'status_items',
      where: 'uploadStatus IN (?, ?)',
      whereArgs: ['pending', 'failed'],
      orderBy: 'createdAt ASC',
    );

    return items.map((item) => _statusItemFromMap(item)).toList();
  }

  @override
  Future<void> updateUploadStatus(String statusId, StatusUploadStatus status, {double? progress}) async {
    final db = await _databaseService.database;

    final updates = <String, dynamic>{
      'uploadStatus': status.name,
    };

    if (progress != null) {
      updates['uploadProgress'] = progress;
    }

    await db.update(
      'status_items',
      updates,
      where: 'id = ?',
      whereArgs: [statusId],
    );
  }

  // Helper methods
  Future<List<StatusItem>> _getStatusItemsForUser(String userId) async {
    final db = await _databaseService.database;

    final items = await db.query(
      'status_items',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'createdAt DESC',
    );

    final result = <StatusItem>[];

    for (final itemData in items) {
      final item = _statusItemFromMap(itemData);

      // Load viewers
      final viewers = await _getStatusViewers(item.id);

      // Load reactions
      final reactions = await _getStatusReactions(item.id);

      result.add(item.copyWith(
        viewers: viewers,
        reactions: reactions,
      ));
    }

    return result;
  }

  Future<List<StatusViewer>> _getStatusViewers(String statusId) async {
    final db = await _databaseService.database;

    final viewers = await db.query(
      'status_viewers',
      where: 'statusItemId = ?',
      whereArgs: [statusId],
    );

    return viewers
        .map((viewer) => StatusViewer(
              userId: viewer['viewerId'] as String,
              viewedAt: DateTime.fromMillisecondsSinceEpoch(viewer['viewedAt'] as int),
              deviceId: viewer['deviceId'] as String?,
            ))
        .toList();
  }

  Future<List<StatusReaction>> _getStatusReactions(String statusId) async {
    final db = await _databaseService.database;

    final reactions = await db.query(
      'status_reactions',
      where: 'statusItemId = ?',
      whereArgs: [statusId],
    );

    return reactions
        .map((reaction) => StatusReaction(
              userId: reaction['userId'] as String,
              emoji: reaction['emoji'] as String,
              reactedAt: DateTime.fromMillisecondsSinceEpoch(reaction['reactedAt'] as int),
            ))
        .toList();
  }

  StatusItem _statusItemFromMap(Map<String, dynamic> map) {
    return StatusItem(
      id: map['id'] as String,
      userId: map['userId'] as String,
      type: StatusType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => StatusType.text,
      ),
      textContent: map['content'] != null ? StatusTextContent.fromMap(jsonDecode(map['content'])) : null,
      mediaUrl: map['mediaUrl'] as String?,
      localPath: map['localPath'] as String?,
      thumbnailUrl: map['thumbnailUrl'] as String?,
      localThumbnailPath: map['localThumbnailPath'] as String?,
      caption: map['caption'] as String?,
      duration: map['duration'] as int?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      expiresAt: DateTime.fromMillisecondsSinceEpoch(map['expiresAt'] as int),
      viewCount: map['viewCount'] as int? ?? 0,
      reactionCount: map['reactionCount'] as int? ?? 0,
      replyCount: map['replyCount'] as int? ?? 0,
      isViewed: (map['isViewed'] as int? ?? 0) == 1,
      isMine: (map['isMine'] as int? ?? 0) == 1,
      uploadStatus: StatusUploadStatus.values.firstWhere(
        (e) => e.name == map['uploadStatus'],
        orElse: () => StatusUploadStatus.pending,
      ),
      uploadProgress: (map['uploadProgress'] as num?)?.toDouble() ?? 0.0,
      uploadSessionId: map['uploadSessionId'] as String?,
      retryCount: map['retryCount'] as int? ?? 0,
      lastRetryAt: map['lastRetryAt'] != null ? DateTime.fromMillisecondsSinceEpoch(map['lastRetryAt'] as int) : null,
    );
  }
}
