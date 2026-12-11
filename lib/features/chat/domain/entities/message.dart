import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

enum MessageType { text, image, video, audio, file, document, call, vidoecall }

enum MessageStatus { pending, sending, sent, delivered, read, failed }

/// Generates a unique, collision-resistant message ID
/// Format: {timestamp}_{uuid} for sortability + uniqueness
String generateMessageId() {
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  final uuid = const Uuid().v4().substring(0, 8);
  return '${timestamp}_$uuid';
}

class Message {
  final String senderId;
  final String receiverId;
  final String text;
  final String? fileUrl;
  final String? localPath; // For offline media
  final String? caption;
  final Timestamp timestamp;
  final Timestamp? clientTimestamp; // Client-side timestamp for clock skew handling
  final String messageId;
  final String? clientMessageId; // Idempotency key - never changes, used for deduplication
  final MessageType messageType;
  final MessageStatus messageStatus; // Enum for type safety
  final String? repliedTo;
  final String? repliedToMessageId;
  final String? repliedToSenderId;
  final bool isRead;
  final bool isDelivered;
  final bool isSent;
  final Timestamp? deliveredAt; // When message was delivered
  final Timestamp? readAt; // When message was read
  final Timestamp? editedAt; // When message was last edited
  final Timestamp? deletedAt; // Soft delete timestamp
  final bool deletedForEveryone; // True if deleted for all participants
  final Map<String, dynamic>? reactions;
  final bool isStarred;
  final int retryCount; // Number of send attempts
  final Timestamp? lastRetryAt; // Last retry timestamp for backoff
  final double? uploadProgress; // 0.0 to 1.0 for media uploads
  final String? uploadSessionId; // For resumable uploads

  Message({
    required this.senderId,
    required this.receiverId,
    this.text = '',
    this.fileUrl,
    this.localPath,
    this.caption,
    required this.timestamp,
    this.clientTimestamp,
    required this.messageId,
    String? clientMessageId,
    required this.messageType,
    this.messageStatus = MessageStatus.pending,
    this.repliedTo,
    this.repliedToMessageId,
    this.repliedToSenderId,
    this.reactions,
    required this.isRead,
    required this.isDelivered,
    required this.isSent,
    this.deliveredAt,
    this.readAt,
    this.editedAt,
    this.deletedAt,
    this.deletedForEveryone = false,
    this.isStarred = false,
    this.retryCount = 0,
    this.lastRetryAt,
    this.uploadProgress,
    this.uploadSessionId,
  }) : clientMessageId = clientMessageId ?? messageId; // Default clientMessageId to messageId for idempotency

  /// Legacy status getter for backward compatibility
  String get status {
    switch (messageStatus) {
      case MessageStatus.pending:
        return 'pending';
      case MessageStatus.sending:
        return 'sending';
      case MessageStatus.sent:
        return 'sent';
      case MessageStatus.delivered:
        return 'delivered';
      case MessageStatus.read:
        return 'read';
      case MessageStatus.failed:
        return 'failed';
    }
  }

  /// Check if message can be retried
  bool get canRetry => messageStatus == MessageStatus.failed && retryCount < 5;

  /// Check if message is pending upload
  bool get isPendingUpload => messageStatus == MessageStatus.pending && localPath != null && (fileUrl == null || fileUrl!.isEmpty);

  /// Check if message was edited
  bool get wasEdited => editedAt != null;

  /// Check if message was deleted
  bool get wasDeleted => deletedAt != null;

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'text': text,
      'fileUrl': fileUrl,
      'localPath': localPath,
      'caption': caption,
      'timestamp': timestamp,
      'clientTimestamp': clientTimestamp,
      'messageId': messageId,
      'clientMessageId': clientMessageId,
      'messageType': messageType.name,
      'status': messageStatus.name,
      'repliedTo': repliedTo,
      'repliedToMessageId': repliedToMessageId,
      'repliedToSenderId': repliedToSenderId,
      'reactions': reactions,
      'isRead': isRead,
      'isDelivered': isDelivered,
      'isSent': isSent,
      'deliveredAt': deliveredAt,
      'readAt': readAt,
      'editedAt': editedAt,
      'deletedAt': deletedAt,
      'deletedForEveryone': deletedForEveryone,
      'isStarred': isStarred,
      'retryCount': retryCount,
      'lastRetryAt': lastRetryAt,
      'uploadProgress': uploadProgress,
      'uploadSessionId': uploadSessionId,
    };
  }

  /// Minimal map for Firestore (excludes local-only fields)
  Map<String, dynamic> toFirestoreMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'text': text,
      'fileUrl': fileUrl,
      'caption': caption,
      'timestamp': timestamp,
      'clientTimestamp': clientTimestamp,
      'messageId': messageId,
      'clientMessageId': clientMessageId,
      'messageType': messageType.name,
      'status': messageStatus.name,
      'repliedTo': repliedTo,
      'repliedToMessageId': repliedToMessageId,
      'repliedToSenderId': repliedToSenderId,
      'reactions': reactions,
      'isRead': isRead,
      'isDelivered': isDelivered,
      'isSent': isSent,
      'deliveredAt': deliveredAt,
      'readAt': readAt,
      'editedAt': editedAt,
      'deletedAt': deletedAt,
      'deletedForEveryone': deletedForEveryone,
      'isStarred': isStarred,
    };
  }

  factory Message.fromMap(Map<String, dynamic> map) {
    return Message(
      senderId: map['senderId'] as String,
      receiverId: map['receiverId'] as String,
      text: map['text'] as String? ?? '',
      fileUrl: map['fileUrl'] as String?,
      localPath: map['localPath'] as String?,
      caption: map['caption'] as String?,
      timestamp: map['timestamp'] as Timestamp,
      clientTimestamp: map['clientTimestamp'] as Timestamp?,
      messageId: map['messageId'] as String,
      clientMessageId: map['clientMessageId'] as String?,
      messageType: MessageType.values.firstWhere(
        (e) => e.name == map['messageType'],
        orElse: () => MessageType.text,
      ),
      messageStatus: _parseMessageStatus(map['status']),
      repliedTo: map['repliedTo'] as String?,
      repliedToMessageId: map['repliedToMessageId'] as String?,
      repliedToSenderId: map['repliedToSenderId'] as String?,
      reactions: map['reactions'] != null ? Map<String, dynamic>.from(map['reactions']) : null,
      isRead: map['isRead'] as bool? ?? false,
      isDelivered: map['isDelivered'] as bool? ?? false,
      isSent: map['isSent'] as bool? ?? false,
      deliveredAt: map['deliveredAt'] as Timestamp?,
      readAt: map['readAt'] as Timestamp?,
      editedAt: map['editedAt'] as Timestamp?,
      deletedAt: map['deletedAt'] as Timestamp?,
      deletedForEveryone: map['deletedForEveryone'] as bool? ?? false,
      isStarred: map['isStarred'] as bool? ?? false,
      retryCount: map['retryCount'] as int? ?? 0,
      lastRetryAt: map['lastRetryAt'] as Timestamp?,
      uploadProgress: (map['uploadProgress'] as num?)?.toDouble(),
      uploadSessionId: map['uploadSessionId'] as String?,
    );
  }

  /// Parse status string to enum with backward compatibility
  static MessageStatus _parseMessageStatus(dynamic status) {
    if (status == null) return MessageStatus.pending;
    final statusStr = status.toString().toLowerCase();
    switch (statusStr) {
      case 'pending':
        return MessageStatus.pending;
      case 'sending':
        return MessageStatus.sending;
      case 'sent':
        return MessageStatus.sent;
      case 'delivered':
        return MessageStatus.delivered;
      case 'read':
        return MessageStatus.read;
      case 'failed':
        return MessageStatus.failed;
      default:
        return MessageStatus.pending;
    }
  }

  Message copyWith({
    String? senderId,
    String? receiverId,
    String? text,
    String? fileUrl,
    String? localPath,
    String? caption,
    Timestamp? timestamp,
    Timestamp? clientTimestamp,
    String? messageId,
    String? clientMessageId,
    MessageType? messageType,
    MessageStatus? messageStatus,
    String? repliedTo,
    String? repliedToMessageId,
    String? repliedToSenderId,
    Map<String, dynamic>? reactions,
    bool? isRead,
    bool? isDelivered,
    bool? isSent,
    Timestamp? deliveredAt,
    Timestamp? readAt,
    Timestamp? editedAt,
    Timestamp? deletedAt,
    bool? deletedForEveryone,
    bool? isStarred,
    int? retryCount,
    Timestamp? lastRetryAt,
    double? uploadProgress,
    String? uploadSessionId,
  }) {
    return Message(
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      text: text ?? this.text,
      fileUrl: fileUrl ?? this.fileUrl,
      localPath: localPath ?? this.localPath,
      caption: caption ?? this.caption,
      timestamp: timestamp ?? this.timestamp,
      clientTimestamp: clientTimestamp ?? this.clientTimestamp,
      messageId: messageId ?? this.messageId,
      clientMessageId: clientMessageId ?? this.clientMessageId,
      messageType: messageType ?? this.messageType,
      messageStatus: messageStatus ?? this.messageStatus,
      repliedTo: repliedTo ?? this.repliedTo,
      repliedToMessageId: repliedToMessageId ?? this.repliedToMessageId,
      repliedToSenderId: repliedToSenderId ?? this.repliedToSenderId,
      reactions: reactions ?? this.reactions,
      isRead: isRead ?? this.isRead,
      isDelivered: isDelivered ?? this.isDelivered,
      isSent: isSent ?? this.isSent,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      editedAt: editedAt ?? this.editedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deletedForEveryone: deletedForEveryone ?? this.deletedForEveryone,
      isStarred: isStarred ?? this.isStarred,
      retryCount: retryCount ?? this.retryCount,
      lastRetryAt: lastRetryAt ?? this.lastRetryAt,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      uploadSessionId: uploadSessionId ?? this.uploadSessionId,
    );
  }

  /// Create a copy with incremented retry count
  Message incrementRetry() {
    return copyWith(
      retryCount: retryCount + 1,
      lastRetryAt: Timestamp.now(),
    );
  }

  /// Create a copy marked as failed
  Message markFailed() {
    return copyWith(messageStatus: MessageStatus.failed);
  }

  /// Create a copy marked as sent
  Message markSent() {
    return copyWith(
      messageStatus: MessageStatus.sent,
      isSent: true,
    );
  }

  /// Create a copy marked as delivered
  Message markDelivered() {
    return copyWith(
      messageStatus: MessageStatus.delivered,
      isDelivered: true,
      deliveredAt: Timestamp.now(),
    );
  }

  /// Create a copy marked as read
  Message markRead() {
    return copyWith(
      messageStatus: MessageStatus.read,
      isRead: true,
      readAt: Timestamp.now(),
    );
  }

  @override
  String toString() {
    return 'Message(id: $messageId, type: $messageType, status: $messageStatus, text: ${text.length > 20 ? '${text.substring(0, 20)}...' : text})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Message && other.messageId == messageId;
  }

  @override
  int get hashCode => messageId.hashCode;
}
