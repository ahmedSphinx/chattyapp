import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

enum StatusType { text, image, video, audio }

enum StatusUploadStatus { pending, uploading, uploaded, failed }

/// Generates a unique, collision-resistant status item ID
/// Format: status_{timestamp}_{uuid} for sortability + uniqueness
String generateStatusItemId() {
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  final uuid = const Uuid().v4().substring(0, 8);
  return 'status_${timestamp}_$uuid';
}

class StatusTextContent {
  final String text;
  final String backgroundColor;
  final String font;

  const StatusTextContent({
    required this.text,
    this.backgroundColor = '#FF5722',
    this.font = 'default',
  });

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'backgroundColor': backgroundColor,
      'font': font,
    };
  }

  factory StatusTextContent.fromMap(Map<String, dynamic> map) {
    return StatusTextContent(
      text: map['text'] ?? '',
      backgroundColor: map['backgroundColor'] ?? '#FF5722',
      font: map['font'] ?? 'default',
    );
  }
}

class StatusViewer {
  final String userId;
  final DateTime viewedAt;
  final String? deviceId;

  const StatusViewer({
    required this.userId,
    required this.viewedAt,
    this.deviceId,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'viewedAt': viewedAt.millisecondsSinceEpoch,
      'deviceId': deviceId,
    };
  }

  factory StatusViewer.fromMap(Map<String, dynamic> map) {
    return StatusViewer(
      userId: map['userId'],
      viewedAt: DateTime.fromMillisecondsSinceEpoch(map['viewedAt']),
      deviceId: map['deviceId'],
    );
  }
}

class StatusReaction {
  final String userId;
  final String emoji;
  final DateTime reactedAt;

  const StatusReaction({
    required this.userId,
    required this.emoji,
    required this.reactedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'emoji': emoji,
      'reactedAt': reactedAt.millisecondsSinceEpoch,
    };
  }

  factory StatusReaction.fromMap(Map<String, dynamic> map) {
    return StatusReaction(
      userId: map['userId'],
      emoji: map['emoji'],
      reactedAt: DateTime.fromMillisecondsSinceEpoch(map['reactedAt']),
    );
  }
}

class StatusItem {
  final String id;
  final String userId;
  final StatusType type;
  final StatusTextContent? textContent;
  final String? mediaUrl;
  final String? localPath; // For offline media
  final String? thumbnailUrl;
  final String? localThumbnailPath;
  final String? caption;
  final int? duration; // seconds for video/audio
  final DateTime createdAt;
  final DateTime expiresAt;
  final int viewCount;
  final int reactionCount;
  final int replyCount;
  final bool isViewed;
  final bool isMine;
  final StatusUploadStatus uploadStatus;
  final double uploadProgress;
  final String? uploadSessionId;
  final int retryCount;
  final DateTime? lastRetryAt;
  final List<StatusViewer> viewers;
  final List<StatusReaction> reactions;

  StatusItem({
    required this.id,
    required this.userId,
    required this.type,
    this.textContent,
    this.mediaUrl,
    this.localPath,
    this.thumbnailUrl,
    this.localThumbnailPath,
    this.caption,
    this.duration,
    required this.createdAt,
    required this.expiresAt,
    this.viewCount = 0,
    this.reactionCount = 0,
    this.replyCount = 0,
    this.isViewed = false,
    this.isMine = false,
    this.uploadStatus = StatusUploadStatus.pending,
    this.uploadProgress = 0.0,
    this.uploadSessionId,
    this.retryCount = 0,
    this.lastRetryAt,
    this.viewers = const [],
    this.reactions = const [],
  });

  /// Check if status has expired
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Check if status can be retried
  bool get canRetry => uploadStatus == StatusUploadStatus.failed && retryCount < 3;

  /// Check if status is pending upload
  bool get isPendingUpload => uploadStatus == StatusUploadStatus.pending && localPath != null && (mediaUrl == null || mediaUrl!.isEmpty);

  /// Get time remaining until expiry
  Duration get timeUntilExpiry => expiresAt.difference(DateTime.now());

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type.name,
      'textContent': textContent?.toMap(),
      'mediaUrl': mediaUrl,
      'localPath': localPath,
      'thumbnailUrl': thumbnailUrl,
      'localThumbnailPath': localThumbnailPath,
      'caption': caption,
      'duration': duration,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'expiresAt': expiresAt.millisecondsSinceEpoch,
      'viewCount': viewCount,
      'reactionCount': reactionCount,
      'replyCount': replyCount,
      'isViewed': isViewed,
      'isMine': isMine,
      'uploadStatus': uploadStatus.name,
      'uploadProgress': uploadProgress,
      'uploadSessionId': uploadSessionId,
      'retryCount': retryCount,
      'lastRetryAt': lastRetryAt?.millisecondsSinceEpoch,
      'viewers': viewers.map((v) => v.toMap()).toList(),
      'reactions': reactions.map((r) => r.toMap()).toList(),
    };
  }

  /// Minimal map for Firestore (excludes local-only fields)
  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type.name,
      'textContent': textContent?.toMap(),
      'mediaUrl': mediaUrl,
      'thumbnailUrl': thumbnailUrl,
      'caption': caption,
      'duration': duration,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'viewCount': viewCount,
      'reactionCount': reactionCount,
      'replyCount': replyCount,
    };
  }

  factory StatusItem.fromMap(Map<String, dynamic> map) {
    return StatusItem(
      id: map['id'],
      userId: map['userId'],
      type: StatusType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => StatusType.text,
      ),
      textContent: _parseTextContent(map['textContent']),
      mediaUrl: map['mediaUrl'],
      localPath: map['localPath'],
      thumbnailUrl: map['thumbnailUrl'],
      localThumbnailPath: map['localThumbnailPath'],
      caption: map['caption'],
      duration: map['duration'],
      createdAt: map['createdAt'] is Timestamp ? (map['createdAt'] as Timestamp).toDate() : DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
      expiresAt: map['expiresAt'] is Timestamp ? (map['expiresAt'] as Timestamp).toDate() : DateTime.fromMillisecondsSinceEpoch(map['expiresAt']),
      viewCount: map['viewCount'] ?? 0,
      reactionCount: map['reactionCount'] ?? 0,
      replyCount: map['replyCount'] ?? 0,
      isViewed: _parseBool(map['isViewed']),
      isMine: _parseBool(map['isMine']),
      uploadStatus: StatusUploadStatus.values.firstWhere(
        (e) => e.name == map['uploadStatus'],
        orElse: () => StatusUploadStatus.pending,
      ),
      uploadProgress: (map['uploadProgress'] ?? 0.0).toDouble(),
      uploadSessionId: map['uploadSessionId'],
      retryCount: map['retryCount'] ?? 0,
      lastRetryAt: map['lastRetryAt'] != null ? DateTime.fromMillisecondsSinceEpoch(map['lastRetryAt']) : null,
      viewers: _parseViewers(map['viewers']),
      reactions: _parseReactions(map['reactions']),
    );
  }

  static StatusTextContent? _parseTextContent(dynamic textContent) {
    if (textContent == null) return null;

    if (textContent is String) {
      try {
        final Map<String, dynamic> jsonMap = Map<String, dynamic>.from(jsonDecode(textContent) as Map);
        return StatusTextContent.fromMap(jsonMap);
      } catch (e) {
        return null;
      }
    }

    if (textContent is Map<String, dynamic>) {
      return StatusTextContent.fromMap(textContent);
    }

    return null;
  }

  static List<StatusViewer> _parseViewers(dynamic viewers) {
    if (viewers == null) return [];

    if (viewers is String) {
      try {
        final List<dynamic> jsonList = jsonDecode(viewers) as List;
        return jsonList.map((v) => StatusViewer.fromMap(v)).toList();
      } catch (e) {
        return [];
      }
    }

    if (viewers is List<dynamic>) {
      return viewers.map((v) => StatusViewer.fromMap(v)).toList();
    }

    return [];
  }

  static List<StatusReaction> _parseReactions(dynamic reactions) {
    if (reactions == null) return [];

    if (reactions is String) {
      try {
        final List<dynamic> jsonList = jsonDecode(reactions) as List;
        return jsonList.map((r) => StatusReaction.fromMap(r)).toList();
      } catch (e) {
        return [];
      }
    }

    if (reactions is List<dynamic>) {
      return reactions.map((r) => StatusReaction.fromMap(r)).toList();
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

  StatusItem copyWith({
    String? id,
    String? userId,
    StatusType? type,
    StatusTextContent? textContent,
    String? mediaUrl,
    String? localPath,
    String? thumbnailUrl,
    String? localThumbnailPath,
    String? caption,
    int? duration,
    DateTime? createdAt,
    DateTime? expiresAt,
    int? viewCount,
    int? reactionCount,
    int? replyCount,
    bool? isViewed,
    bool? isMine,
    StatusUploadStatus? uploadStatus,
    double? uploadProgress,
    String? uploadSessionId,
    int? retryCount,
    DateTime? lastRetryAt,
    List<StatusViewer>? viewers,
    List<StatusReaction>? reactions,
  }) {
    return StatusItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      textContent: textContent ?? this.textContent,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      localPath: localPath ?? this.localPath,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      localThumbnailPath: localThumbnailPath ?? this.localThumbnailPath,
      caption: caption ?? this.caption,
      duration: duration ?? this.duration,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      viewCount: viewCount ?? this.viewCount,
      reactionCount: reactionCount ?? this.reactionCount,
      replyCount: replyCount ?? this.replyCount,
      isViewed: isViewed ?? this.isViewed,
      isMine: isMine ?? this.isMine,
      uploadStatus: uploadStatus ?? this.uploadStatus,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      uploadSessionId: uploadSessionId ?? this.uploadSessionId,
      retryCount: retryCount ?? this.retryCount,
      lastRetryAt: lastRetryAt ?? this.lastRetryAt,
      viewers: viewers ?? this.viewers,
      reactions: reactions ?? this.reactions,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StatusItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'StatusItem(id: $id, type: $type, uploadStatus: $uploadStatus, isExpired: $isExpired)';
  }
}
