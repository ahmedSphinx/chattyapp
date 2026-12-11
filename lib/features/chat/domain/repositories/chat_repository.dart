import 'dart:io';
import 'package:chattyapp/features/chat/data/datasources/chat_remote_data_source.dart'; // Import FileUploadProgress
import 'package:chattyapp/features/chat/domain/entities/conversation.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';

abstract class ChatRepository {
  Future<void> sendMessage(Message message, Map<String, dynamic> args);
  Stream<FileUploadProgress> sendMediaMessage(Message message, File file, Map<String, dynamic> args);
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
  String getChatId(String senderId, String receiverId);
  Future<void> retryFailedMessage(String messageId);
  Future<List<Message>> getFailedMessages();
}
