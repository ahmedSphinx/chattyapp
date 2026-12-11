import 'dart:convert';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/domain/entities/status_privacy_settings.dart';

class StatusCollection {
  final String userId;
  final String userName;
  final String? userProfilePic;
  final DateTime lastUpdated;
  final int totalItems;
  final int unseenCount;
  final StatusPrivacySettings privacySettings;
  final List<StatusItem> items;
  final bool isOwn;
  final DateTime? lastSyncedAt;

  const StatusCollection({
    required this.userId,
    required this.userName,
    this.userProfilePic,
    required this.lastUpdated,
    this.totalItems = 0,
    this.unseenCount = 0,
    this.privacySettings = const StatusPrivacySettings(),
    this.items = const [],
    this.isOwn = false,
    this.lastSyncedAt,
  });

  /// Check if collection has any unseen items
  bool get hasUnseen => unseenCount > 0;

  /// Check if collection has expired (all items expired)
  bool get isExpired {
    if (items.isEmpty) return true;
    return items.every((item) => item.isExpired);
  }

  /// Get the most recent item for preview
  StatusItem? get latestItem {
    if (items.isEmpty) return null;
    return items.reduce((a, b) => a.createdAt.isAfter(b.createdAt) ? a : b);
  }

  /// Get active (non-expired) items
  List<StatusItem> get activeItems {
    return items.where((item) => !item.isExpired).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// Get unseen items for current user
  List<StatusItem> get unseenItems {
    return items.where((item) => !item.isViewed && !item.isExpired).toList();
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userProfilePic': userProfilePic,
      'lastUpdated': lastUpdated.millisecondsSinceEpoch,
      'totalItems': totalItems,
      'unseenCount': unseenCount,
      'privacySettings': privacySettings.toMap(),
      'items': items.map((item) => item.toMap()).toList(),
      'isOwn': isOwn,
      'lastSyncedAt': lastSyncedAt?.millisecondsSinceEpoch,
    };
  }

  /// Minimal map for Firestore (excludes local-only fields)
  Map<String, dynamic> toFirestoreMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userProfilePic': userProfilePic,
      'lastUpdated': lastUpdated.millisecondsSinceEpoch,
      'totalItems': totalItems,
      'unseenCount': unseenCount,
      'privacySettings': privacySettings.toMap(),
    };
  }

  factory StatusCollection.fromMap(Map<String, dynamic> map) {
    return StatusCollection(
      userId: map['userId'],
      userName: map['userName'],
      userProfilePic: map['userProfilePic'],
      lastUpdated: DateTime.fromMillisecondsSinceEpoch(map['lastUpdated']),
      totalItems: map['totalItems'] ?? 0,
      unseenCount: map['unseenCount'] ?? 0,
      privacySettings: _parsePrivacySettings(map['privacySettings']),
      items: _parseStatusItems(map['items']),
      isOwn: _parseBool(map['isOwn']),
      lastSyncedAt: map['lastSyncedAt'] != null ? DateTime.fromMillisecondsSinceEpoch(map['lastSyncedAt']) : null,
    );
  }

  static StatusPrivacySettings _parsePrivacySettings(dynamic privacySettings) {
    if (privacySettings == null) return const StatusPrivacySettings();

    if (privacySettings is String) {
      // Parse JSON string if stored as string in database
      try {
        final Map<String, dynamic> jsonMap = Map<String, dynamic>.from(jsonDecode(privacySettings) as Map);
        return StatusPrivacySettings.fromMap(jsonMap);
      } catch (e) {
        return const StatusPrivacySettings();
      }
    }

    if (privacySettings is Map<String, dynamic>) {
      return StatusPrivacySettings.fromMap(privacySettings);
    }

    return const StatusPrivacySettings();
  }

  static List<StatusItem> _parseStatusItems(dynamic items) {
    if (items == null) return [];

    if (items is String) {
      // Parse JSON string if stored as string in database
      try {
        final List<dynamic> jsonList = jsonDecode(items) as List;
        return jsonList.map((item) => StatusItem.fromMap(item)).toList();
      } catch (e) {
        return [];
      }
    }

    if (items is List<dynamic>) {
      return items.map((item) => StatusItem.fromMap(item)).toList();
    }

    return [];
  }

  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      final lower = value.toLowerCase();
      return lower == 'true' || lower == '1';
    }
    return false;
  }

  StatusCollection copyWith({
    String? userId,
    String? userName,
    String? userProfilePic,
    DateTime? lastUpdated,
    int? totalItems,
    int? unseenCount,
    StatusPrivacySettings? privacySettings,
    List<StatusItem>? items,
    bool? isOwn,
    DateTime? lastSyncedAt,
  }) {
    return StatusCollection(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userProfilePic: userProfilePic ?? this.userProfilePic,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      totalItems: totalItems ?? this.totalItems,
      unseenCount: unseenCount ?? this.unseenCount,
      privacySettings: privacySettings ?? this.privacySettings,
      items: items ?? this.items,
      isOwn: isOwn ?? this.isOwn,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  /// Add a new status item to the collection
  StatusCollection addItem(StatusItem item) {
    final updatedItems = [...items, item];
    return copyWith(
      items: updatedItems,
      totalItems: updatedItems.length,
      lastUpdated: item.createdAt,
      unseenCount: item.isMine ? unseenCount : unseenCount + 1,
    );
  }

  /// Remove a status item from the collection
  StatusCollection removeItem(String itemId) {
    final updatedItems = items.where((item) => item.id != itemId).toList();
    final removedItem = items.firstWhere((item) => item.id == itemId);

    return copyWith(
      items: updatedItems,
      totalItems: updatedItems.length,
      unseenCount: removedItem.isViewed || removedItem.isMine ? unseenCount : unseenCount - 1,
    );
  }

  /// Mark an item as viewed
  StatusCollection markItemViewed(String itemId) {
    final updatedItems = items.map((item) {
      if (item.id == itemId && !item.isViewed) {
        return item.copyWith(isViewed: true);
      }
      return item;
    }).toList();

    final wasUnseen = items.any((item) => item.id == itemId && !item.isViewed);

    return copyWith(
      items: updatedItems,
      unseenCount: wasUnseen ? unseenCount - 1 : unseenCount,
    );
  }

  /// Update privacy settings
  StatusCollection updatePrivacySettings(StatusPrivacySettings newSettings) {
    return copyWith(privacySettings: newSettings);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StatusCollection && other.userId == userId;
  }

  @override
  int get hashCode => userId.hashCode;

  @override
  String toString() {
    return 'StatusCollection(userId: $userId, userName: $userName, totalItems: $totalItems, unseenCount: $unseenCount)';
  }
}
