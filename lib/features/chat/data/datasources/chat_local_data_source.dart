import 'package:chattyapp/core/database/local_database_service.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sqflite/sqflite.dart';

abstract class ChatLocalDataSource {
  Future<void> saveMessage(Message message, String chatId, {String? status});
  Future<List<Message>> getMessages(String chatId);
  Future<List<Message>> getPendingMessages();
  Future<void> updateMessageStatus(String messageId, String status);
}

class ChatLocalDataSourceImpl implements ChatLocalDataSource {
  final LocalDatabaseService _databaseService;

  ChatLocalDataSourceImpl(this._databaseService);

  @override
  Future<List<Message>> getMessages(String chatId) async {
    final db = await _databaseService.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'messages',
      where: 'chatId = ?',
      whereArgs: [chatId],
      orderBy: 'timestamp ASC',
    );

    return List.generate(maps.length, (i) => _fromDbMap(maps[i]));
  }

  @override
  Future<List<Message>> getPendingMessages() async {
    final db = await _databaseService.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'messages',
      where: 'status = ?',
      whereArgs: ['pending'],
      orderBy: 'timestamp ASC',
    );

    return List.generate(maps.length, (i) => _fromDbMap(maps[i]));
  }

  @override
  Future<void> saveMessage(Message message, String chatId, {String? status}) async {
    final db = await _databaseService.database;
    await db.insert(
      'messages',
      _toDbMap(message, chatId, status: status),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateMessageStatus(String messageId, String status) async {
    final db = await _databaseService.database;
    await db.update(
      'messages',
      {'status': status},
      where: 'id = ?',
      whereArgs: [messageId],
    );
  }

  // --- Mappers ---

  Map<String, dynamic> _toDbMap(Message message, String chatId, {String? status}) {
    return {
      'id': message.messageId,
      'clientMessageId': message.clientMessageId ?? message.messageId,
      'chatId': chatId,
      'senderId': message.senderId,
      'receiverId': message.receiverId,
      'content': message.text,
      'caption': message.caption,
      'timestamp': message.timestamp.millisecondsSinceEpoch,
      'clientTimestamp': message.clientTimestamp?.millisecondsSinceEpoch,
      'status': status ?? message.status,
      'messageType': message.messageType.name,
      'mediaUrl': message.fileUrl,
      'localPath': message.localPath,
      'isRead': message.isRead ? 1 : 0,
      'isDelivered': message.isDelivered ? 1 : 0,
      'isSent': message.isSent ? 1 : 0,
      'deliveredAt': message.deliveredAt?.millisecondsSinceEpoch,
      'readAt': message.readAt?.millisecondsSinceEpoch,
      'editedAt': message.editedAt?.millisecondsSinceEpoch,
      'deletedAt': message.deletedAt?.millisecondsSinceEpoch,
      'deletedForEveryone': message.deletedForEveryone ? 1 : 0,
      'isStarred': message.isStarred ? 1 : 0,
      'retryCount': message.retryCount,
      'lastRetryAt': message.lastRetryAt?.millisecondsSinceEpoch,
      'uploadProgress': message.uploadProgress,
      'uploadSessionId': message.uploadSessionId,
      'repliedToMessageId': message.repliedToMessageId,
      'repliedTo': message.repliedTo,
      'repliedToSenderId': message.repliedToSenderId,
    };
  }

  Message _fromDbMap(Map<String, dynamic> map) {
    return Message(
      messageId: map['id'] as String,
      clientMessageId: map['clientMessageId'] as String?,
      senderId: map['senderId'] as String,
      receiverId: map['receiverId'] as String,
      text: (map['content'] as String?) ?? '',
      caption: map['caption'] as String?,
      timestamp: Timestamp.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      clientTimestamp: map['clientTimestamp'] != null ? Timestamp.fromMillisecondsSinceEpoch(map['clientTimestamp'] as int) : null,
      messageType: MessageType.values.firstWhere(
        (e) => e.name == map['messageType'],
        orElse: () => MessageType.text,
      ),
      fileUrl: map['mediaUrl'] as String?,
      localPath: map['localPath'] as String?,
      messageStatus: _parseStatus(map['status'] as String?),
      isRead: (map['isRead'] as int?) == 1,
      isDelivered: (map['isDelivered'] as int?) == 1,
      isSent: (map['isSent'] as int?) == 1,
      deliveredAt: map['deliveredAt'] != null ? Timestamp.fromMillisecondsSinceEpoch(map['deliveredAt'] as int) : null,
      readAt: map['readAt'] != null ? Timestamp.fromMillisecondsSinceEpoch(map['readAt'] as int) : null,
      editedAt: map['editedAt'] != null ? Timestamp.fromMillisecondsSinceEpoch(map['editedAt'] as int) : null,
      deletedAt: map['deletedAt'] != null ? Timestamp.fromMillisecondsSinceEpoch(map['deletedAt'] as int) : null,
      deletedForEveryone: (map['deletedForEveryone'] as int?) == 1,
      isStarred: (map['isStarred'] as int?) == 1,
      retryCount: map['retryCount'] as int? ?? 0,
      lastRetryAt: map['lastRetryAt'] != null ? Timestamp.fromMillisecondsSinceEpoch(map['lastRetryAt'] as int) : null,
      uploadProgress: (map['uploadProgress'] as num?)?.toDouble(),
      uploadSessionId: map['uploadSessionId'] as String?,
      repliedToMessageId: map['repliedToMessageId'] as String?,
      repliedTo: map['repliedTo'] as String?,
      repliedToSenderId: map['repliedToSenderId'] as String?,
    );
  }

  MessageStatus _parseStatus(String? status) {
    switch (status) {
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
}
