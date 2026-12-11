import 'dart:async';
import 'dart:io';

import 'package:chattyapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:chattyapp/features/chat/data/datasources/chat_local_data_source.dart';
import 'package:chattyapp/features/chat/data/datasources/chat_remote_data_source.dart';
import 'package:chattyapp/features/chat/domain/entities/conversation.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:chattyapp/features/chat/data/datasources/conversation_local_data_source.dart';
import 'package:chattyapp/features/chat/domain/repositories/chat_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as p;

import '../../../../core/services/app_logging_service.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDataSource remoteDataSource;
  final ChatLocalDataSource localDataSource;
  final ConversationLocalDataSource conversationLocalDataSource;
  final Connectivity connectivity;
  final Uuid uuid;
  final Dio dio;
  final AuthRepository authRepository;

  StreamSubscription? _connectivitySubscription;

  ChatRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.conversationLocalDataSource,
    required this.connectivity,
    required this.uuid,
    required this.dio,
    required this.authRepository,
  }) {
    _listenForConnectivityChanges();
  }

  void _listenForConnectivityChanges() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = connectivity.onConnectivityChanged.listen((result) {
      if (result.contains(ConnectivityResult.mobile) || result.contains(ConnectivityResult.wifi)) {
        _sendPendingMessages();
      }
    });
  }

  Future<void> _sendPendingMessages() async {
    final pendingMessages = await localDataSource.getPendingMessages();
    for (var message in pendingMessages) {
      try {
        // If it's a media message that hasn't been uploaded yet
        if (message.localPath != null && message.localPath!.isNotEmpty && (message.fileUrl == null || message.fileUrl!.isEmpty)) {
          final file = File(message.localPath!);
          if (await file.exists()) {
            final fileName = p.basename(file.path);
            final filePath = 'chat_media/${getChatId(message.senderId, message.receiverId)}/$fileName';

            String? uploadedFileUrl;
            try {
              await for (var progress in remoteDataSource.uploadFile(file, filePath, message.messageId)) {
                if (progress.fileUrl != null) {
                  uploadedFileUrl = progress.fileUrl;
                  break; // Exit loop once fileUrl is available
                }
              }
              if (uploadedFileUrl != null) {
                final sentMessage = message.copyWith(fileUrl: uploadedFileUrl, messageStatus: MessageStatus.sent);
                await remoteDataSource.sendMessage(sentMessage, {});
                await localDataSource.updateMessageStatus(sentMessage.messageId, 'sent');
              } else {
                // This case should ideally not be reached if uploadFile always provides a fileUrl on success
                throw Exception('File upload completed but no fileUrl was provided.');
              }
            } catch (uploadError) {
              AppLogging.logError('Failed to upload pending media message: ${message.messageId}, error: $uploadError');
              await localDataSource.updateMessageStatus(message.messageId, 'failed');
            }
          }
        } else if (message.messageType == MessageType.text || (message.fileUrl != null && message.fileUrl!.isNotEmpty)) {
          // Handle pending text messages or media messages that were uploaded but not sent
          await remoteDataSource.sendMessage(message, {});
          await localDataSource.updateMessageStatus(message.messageId, 'sent');
        }
      } catch (e) {
        AppLogging.logError('Failed to send pending message: ${message.messageId}, error: $e');
        await localDataSource.updateMessageStatus(message.messageId, 'failed');
      }
    }
  }

  @override
  Stream<List<Message>> getMessages(String senderId, String receiverId) {
    final controller = StreamController<List<Message>>();
    final chatId = getChatId(senderId, receiverId);

    localDataSource.getMessages(chatId).then((localMessages) {
      if (!controller.isClosed) {
        controller.add(localMessages);
      }
    });

    final remoteStream = remoteDataSource.getMessages(senderId, receiverId);
    final remoteStreamSubscription = remoteStream.listen((remoteMessages) async {
      // Save remote messages to local storage (with deduplication via ConflictAlgorithm.replace)
      for (final message in remoteMessages) {
        await localDataSource.saveMessage(message, chatId);
      }
      // Get updated local messages and emit them
      final updatedLocalMessages = await localDataSource.getMessages(chatId);
      if (!controller.isClosed) {
        controller.add(updatedLocalMessages);
      }
    });

    controller.onCancel = () {
      remoteStreamSubscription.cancel();
    };

    return controller.stream;
  }

  @override
  Future<void> sendMessage(Message message, Map<String, dynamic> args) async {
    final chatId = getChatId(message.senderId, message.receiverId);

    // Don't modify the messageId - use the one from chat_screen.dart
    final pendingMessage = message.copyWith(
      messageStatus: MessageStatus.pending,
      clientTimestamp: Timestamp.now(),
    );

    // Save to local database first for immediate UI update
    await localDataSource.saveMessage(pendingMessage, chatId);

    final connectivityResult = await connectivity.checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.mobile) || connectivityResult.contains(ConnectivityResult.wifi)) {
      try {
        // Send to remote with deduplication check
        await remoteDataSource.sendMessage(pendingMessage, args);
        await localDataSource.updateMessageStatus(pendingMessage.messageId, 'sent');
      } catch (e) {
        AppLogging.logError('Failed to send message: $e');
        await localDataSource.updateMessageStatus(pendingMessage.messageId, 'failed');
        // TODO: Add to offline queue for retry when available
      }
    } else {
      // No connectivity - mark as failed for now
      await localDataSource.updateMessageStatus(pendingMessage.messageId, 'failed');
      // TODO: Add to offline queue when available
    }
  }

  @override
  Stream<FileUploadProgress> uploadFile(File file, String path, String messageId) {
    return remoteDataSource.uploadFile(file, path, messageId);
  }

  @override
  Stream<FileUploadProgress> sendMediaMessage(Message message, File file, Map<String, dynamic> args) async* {
    final chatId = getChatId(message.senderId, message.receiverId);
    final messageId = uuid.v4();

    final appDir = await getApplicationDocumentsDirectory();
    final localPath = p.join(appDir.path, 'media', messageId, p.basename(file.path));
    final localFile = File(localPath);
    await localFile.parent.create(recursive: true);
    await file.copy(localPath);

    final pendingMessage = message.copyWith(
      messageId: messageId,
      messageStatus: MessageStatus.pending,
      localPath: localPath,
      clientTimestamp: Timestamp.now(),
    );

    await localDataSource.saveMessage(pendingMessage, chatId);
    yield FileUploadProgress(messageId, 0.0, null); // Emit initial progress

    try {
      await for (var progress in remoteDataSource.uploadFile(file, 'chat_media/${getChatId(message.senderId, message.receiverId)}/${p.basename(file.path)}', messageId)) {
        yield progress.copyWith(messageId: messageId); // Emit progress updates

        if (progress.fileUrl != null) {
          // Upload complete, send the message
          final sentMessage = pendingMessage.copyWith(fileUrl: progress.fileUrl, messageStatus: MessageStatus.sent);
          await remoteDataSource.sendMessage(sentMessage, {});
          await localDataSource.updateMessageStatus(sentMessage.messageId, 'sent');
          yield FileUploadProgress(messageId, 1.0, progress.fileUrl); // Emit final success
          break; // Exit the loop after successful upload and message send
        }
      }
    } catch (e) {
      AppLogging.logError('Upload failed: $e');
      await localDataSource.updateMessageStatus(pendingMessage.messageId, 'failed');
      yield FileUploadProgress(messageId, 0.0, null, error: e.toString()); // Emit error
      rethrow; // Re-throw to propagate the error
    }
  }

  @override
  String getChatId(String senderId, String receiverId) {
    final ids = [senderId, receiverId]..sort();
    return ids.join('_');
  }

  @override
  Stream<List<Conversation>> getConversations(String userId) async* {
    // Emit locally stored conversations first
    final localConversations = await conversationLocalDataSource.getConversations();
    if (localConversations.isNotEmpty) {
      yield localConversations;
    }

    // Then fetch from remote and update local storage
    try {
      final remoteConversations = await remoteDataSource.getConversations(userId).first;
      await conversationLocalDataSource.saveConversations(remoteConversations);
      yield remoteConversations;
    } catch (e) {
      AppLogging.logError('Failed to fetch remote conversations: $e');
      // If remote fetch fails and there were no local conversations, yield an empty list or rethrow
      if (localConversations.isEmpty) {
        yield []; // Or handle error appropriately
      }
    }
  }

  @override
  Future<void> markMessageAsRead(String chatRoomId, String messageId) async {
    await localDataSource.updateMessageStatus(messageId, 'read');
    await remoteDataSource.markMessageAsRead(chatRoomId, messageId);
  }

  @override
  Stream<bool> getTypingStatus(String userId) {
    return remoteDataSource.getTypingStatus(userId);
  }

  @override
  Future<void> updateTypingStatus(String userId, bool isTyping) async {
    return await remoteDataSource.updateTypingStatus(userId, isTyping);
  }

  @override
  Future<void> editMessage(String chatRoomId, String messageId, {String? newText, String? newCaption}) {
    return remoteDataSource.editMessage(chatRoomId, messageId, newText: newText, newCaption: newCaption);
  }

  @override
  Future<void> deleteMessage(String chatRoomId, String messageId, {bool forEveryone = false}) {
    return remoteDataSource.deleteMessage(chatRoomId, messageId, forEveryone: forEveryone);
  }

  @override
  Future<void> reactToMessage(String chatRoomId, String messageId, String reaction) {
    return remoteDataSource.reactToMessage(chatRoomId, messageId, reaction);
  }

  @override
  Future<void> toggleStarMessage(String chatRoomId, String messageId, bool isStarred) {
    return remoteDataSource.toggleStarMessage(chatRoomId, messageId, isStarred);
  }

  @override
  Stream<List<Message>> getStarredMessages(String userId) {
    return remoteDataSource.getStarredMessages(userId);
  }

  @override
  Future<void> markMessageAsDelivered(String chatRoomId, String messageId) async {
    await localDataSource.updateMessageStatus(messageId, 'delivered');
    await remoteDataSource.markMessageAsDelivered(chatRoomId, messageId);
  }

  @override
  Future<void> retryFailedMessage(String messageId) async {
    final db = await localDataSource.getPendingMessages();
    final failedMessages = db.where((m) => m.messageId == messageId && m.messageStatus == MessageStatus.failed).toList();

    if (failedMessages.isEmpty) return;

    final message = failedMessages.first;

    // Check retry count
    if (message.retryCount >= 5) {
      AppLogging.logError('Max retries exceeded for message: $messageId');
      return;
    }

    // Increment retry count
    final updatedMessage = message.incrementRetry();
    final chatId = getChatId(message.senderId, message.receiverId);
    await localDataSource.saveMessage(updatedMessage, chatId);

    // Attempt to resend
    try {
      if (updatedMessage.isPendingUpload) {
        // Media message that needs upload
        final file = File(updatedMessage.localPath!);
        if (await file.exists()) {
          await for (var progress in sendMediaMessage(updatedMessage, file, {})) {
            if (progress.fileUrl != null) {
              break;
            }
          }
        } else {
          // File no longer exists, mark as permanently failed
          await localDataSource.updateMessageStatus(messageId, 'failed');
        }
      } else {
        // Text message or media already uploaded
        await remoteDataSource.sendMessage(updatedMessage, {});
        await localDataSource.updateMessageStatus(messageId, 'sent');
      }
    } catch (e) {
      AppLogging.logError('Retry failed for message $messageId: $e');
      await localDataSource.updateMessageStatus(messageId, 'failed');
    }
  }

  @override
  Future<List<Message>> getFailedMessages() async {
    final pending = await localDataSource.getPendingMessages();
    return pending.where((m) => m.messageStatus == MessageStatus.failed).toList();
  }

  void dispose() {
    _connectivitySubscription?.cancel();
  }
}
