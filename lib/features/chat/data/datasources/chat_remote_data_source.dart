import 'dart:io';

import 'package:chattyapp/features/chat/domain/entities/conversation.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../../core/services/app_logging_service.dart';

class FileUploadProgress {
  final String messageId;
  final double progress;
  final String? fileUrl;
  final String? error;

  FileUploadProgress(this.messageId, this.progress, this.fileUrl, {this.error});

  FileUploadProgress copyWith({
    String? messageId,
    double? progress,
    String? fileUrl,
    String? error,
  }) {
    return FileUploadProgress(
      messageId ?? this.messageId,
      progress ?? this.progress,
      fileUrl ?? this.fileUrl,
      error: error ?? this.error,
    );
  }
}

abstract class ChatRemoteDataSource {
  Future<void> sendMessage(Message message, Map args);
  Stream<List<Message>> getMessages(String senderId, String receiverId);
  Future<void> updateTypingStatus(String userId, bool isTyping);
  Stream<bool> getTypingStatus(String userId);
  Stream<List<Conversation>> getConversations(String userId);
  Future<void> markMessageAsRead(String chatRoomId, String messageId);
  Future<void> markMessageAsDelivered(String chatRoomId, String messageId);
  Stream<FileUploadProgress> uploadFile(File file, String path, String messageId);
  Future<void> editMessage(String chatRoomId, String messageId, {String? newText, String? newCaption});
  Future<void> deleteMessage(String chatRoomId, String messageId, {bool forEveryone = false});
  Future<void> reactToMessage(String chatRoomId, String messageId, String reaction);
  Future<void> toggleStarMessage(String chatRoomId, String messageId, bool isStarred);
  Stream<List<Message>> getStarredMessages(String userId);
  Future<bool> checkDuplicateMessage(String chatRoomId, String clientMessageId);
}

class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _firebaseStorage;

  ChatRemoteDataSourceImpl(this._firestore, this._firebaseStorage);

  String _getChatRoomId(String user1Id, String user2Id) {
    List<String> ids = [user1Id, user2Id];
    ids.sort(); // Sort to ensure consistent chatRoomId
    return ids.join('_');
  }

  @override
  Future<void> sendMessage(Message message, Map args, {bool? firsttime = false}) async {
    final chatRoomId = _getChatRoomId(message.senderId, message.receiverId);

    // Check for duplicate message using clientMessageId
    if (message.clientMessageId != null) {
      final isDuplicate = await checkDuplicateMessage(chatRoomId, message.clientMessageId!);
      if (isDuplicate) {
        AppLogging.logInfo('Duplicate message detected, skipping: ${message.clientMessageId}');
        return; // Skip sending duplicate message
      }
    }

    final messageData = message.copyWith(isSent: true).toMap();

    // Use the client-generated messageId instead of Firestore auto-generated ID
    await _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(message.messageId).set(messageData).then((_) async {
      // Update the last message in the chat document
      final updatedArgs = Map<String, dynamic>.from(args);
      updatedArgs['lastMessage'] = message.messageType == MessageType.text ? message.text : '${message.messageType.name} file';
      updatedArgs['lastMessageTimestamp'] = message.timestamp;

      await _firestore.collection('chats').doc(chatRoomId).set(updatedArgs, SetOptions(merge: true));
    });
  }

  @override
  Stream<List<Message>> getMessages(String senderId, String receiverId) {
    final chatRoomId = _getChatRoomId(senderId, receiverId);
    return _firestore.collection('chats').doc(chatRoomId).collection('messages').orderBy('timestamp', descending: false).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Message.fromMap(doc.data())).toList();
    });
  }

  @override
  Future<void> updateTypingStatus(String userId, bool isTyping) async {
    await _firestore.collection('users').doc(userId).update({
      'isTyping': isTyping,
    });
  }

  @override
  Stream<bool> getTypingStatus(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((snapshot) {
      return snapshot.data()?['isTyping'] ?? false;
    });
  }

  @override
  Stream<List<Conversation>> getConversations(String userId) {
    return _firestore.collection('chats').where('participantIds', arrayContains: userId).orderBy('lastMessageTimestamp', descending: true).snapshots().map((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.map((doc) {
          try {
            final data = doc.data();
            data['conversationId'] = doc.id;
            return Conversation.fromMap(data);
          } catch (e) {
            AppLogging.logError('Error parsing conversation ${doc.id}: $e');
            // Return a default conversation with minimal data
            return Conversation(
              conversationId: doc.id,
              participantIds: [userId],
              lastMessage: 'Error loading conversation',
              lastMessageTimestamp: Timestamp.now(),
              otherParticipantName: 'Unknown User',
              otherParticipantProfilePic: '',
            );
          }
        }).toList();
      }
      return [];
    });
  }

  @override
  Future<void> markMessageAsRead(String chatRoomId, String messageId) async {
    try {
      await _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(messageId).update({
        'isRead': true,
        'status': 'read',
        'readAt': Timestamp.now(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'not-found') {
        AppLogging.logError('Message document not found, could not mark as read: $messageId');
      } else {
        rethrow;
      }
    }
  }

  @override
  Future<void> markMessageAsDelivered(String chatRoomId, String messageId) async {
    try {
      await _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(messageId).update({
        'isDelivered': true,
        'status': 'delivered',
        'deliveredAt': Timestamp.now(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'not-found') {
        AppLogging.logError('Message document not found, could not mark as delivered: $messageId');
      } else {
        rethrow;
      }
    }
  }

  @override
  Stream<FileUploadProgress> uploadFile(File file, String path, String messageId) {
    UploadTask uploadTask = _firebaseStorage.ref().child(path).putFile(file);

    return uploadTask.snapshotEvents.asyncMap((snapshot) async {
      final progress = snapshot.bytesTransferred / snapshot.totalBytes;
      if (snapshot.state == TaskState.success) {
        final fileUrl = await snapshot.ref.getDownloadURL();
        return FileUploadProgress(messageId, 1.0, fileUrl);
      } else {
        return FileUploadProgress(messageId, progress, null);
      }
    });
  }

  @override
  Future<void> editMessage(String chatRoomId, String messageId, {String? newText, String? newCaption}) async {
    Map<String, dynamic> updates = {
      'editedAt': Timestamp.now(), // Always set editedAt when editing
    };
    if (newText != null) {
      updates['text'] = newText;
    }
    if (newCaption != null) {
      updates['caption'] = newCaption;
    }
    if (updates.length > 1) {
      // More than just editedAt
      await _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(messageId).update(updates);
    }
  }

  @override
  Future<void> deleteMessage(String chatRoomId, String messageId, {bool forEveryone = false}) async {
    if (forEveryone) {
      // Soft delete for everyone - keep the document but mark as deleted
      await _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(messageId).update({
        'deletedAt': Timestamp.now(),
        'deletedForEveryone': true,
        'text': '', // Clear text content
        'fileUrl': null, // Clear file URL
        'caption': null, // Clear caption
      });
    } else {
      // Delete for me only - could use a deletedFor array, but for simplicity we hard delete
      // In production, you'd want to track per-user deletion
      await _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(messageId).delete();
    }
  }

  /// Check if a message with the same clientMessageId already exists (for deduplication)
  @override
  Future<bool> checkDuplicateMessage(String chatRoomId, String clientMessageId) async {
    final query = await _firestore.collection('chats').doc(chatRoomId).collection('messages').where('clientMessageId', isEqualTo: clientMessageId).limit(1).get();
    return query.docs.isNotEmpty;
  }

  @override
  Future<void> reactToMessage(String chatRoomId, String messageId, String reaction) async {
    final user = FirebaseAuth.instance.currentUser!;
    final docRef = _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(messageId);

    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) {
        throw Exception("Message does not exist!");
      }

      final reactions = Map<String, dynamic>.from(snapshot.data()!['reactions'] ?? {}); // Changed to dynamic

      if (reactions.containsKey(user.uid) && reactions[user.uid]['emoji'] == reaction) {
        // User is removing their reaction
        reactions.remove(user.uid);
      } else {
        // User is adding or changing their reaction
        reactions[user.uid] = {
          'emoji': reaction,
          'timestamp': Timestamp.now(), // Store timestamp
        };
      }

      transaction.update(docRef, {'reactions': reactions});
    });
  }

  @override
  Future<void> toggleStarMessage(String chatRoomId, String messageId, bool isStarred) async {
    final docRef = _firestore.collection('chats').doc(chatRoomId).collection('messages').doc(messageId);
    await docRef.update({'isStarred': isStarred});
  }

  @override
  Stream<List<Message>> getStarredMessages(String userId) {
    return _firestore.collectionGroup('messages').where('isStarred', isEqualTo: true).where('senderId', isEqualTo: userId).orderBy('timestamp', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Message.fromMap(doc.data());
      }).toList();
    });
  }
}
