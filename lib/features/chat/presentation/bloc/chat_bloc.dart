// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:chattyapp/features/chat/domain/entities/conversation.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:chattyapp/features/chat/domain/repositories/chat_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import 'chat_event.dart';
import 'chat_state.dart';

/// ChatBloc is a drop-in replacement for ChatCubit with the same public API
/// (methods) so that the UI can be migrated gradually. It also supports
/// event-based handlers via [ChatEvent] in the future.
class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final ChatRepository chatRepository;
  final ImagePicker _picker = ImagePicker();
  final ImageCropper _cropper = ImageCropper();

  ChatBloc({required this.chatRepository}) : super(ChatInitial());

  // ===== Methods mirroring existing ChatCubit API =====

  Future<void> sendMessage(Message message, Map<String, dynamic> args) async {
    try {
      if (message.messageType == MessageType.text) {
        final updatedArgs = Map<String, dynamic>.from(args);
        updatedArgs['participantIds'] = [message.senderId, message.receiverId];
        await chatRepository.sendMessage(message, updatedArgs);
      } else {
        // Media messages are handled by sendMediaMessage
        throw Exception('Media messages should be sent via sendMediaMessage');
      }
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error sending message: $e'));
    }
  }

  Stream<List<Message>> getMessages(String senderId, String receiverId) {
    return chatRepository.getMessages(senderId, receiverId);
  }

  Future<void> getMessagesAndEmit(String senderId, String receiverId) async {
    if (isClosed) return;
    emit(ChatLoading());
    try {
      await for (var messages in chatRepository.getMessages(senderId, receiverId)) {
        if (isClosed) return;
        emit(ChatMessagesLoaded(messages));
      }
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error loading messages: $e'));
    }
  }

  Future<void> updateTypingStatus(String userId, bool isTyping) async {
    try {
      await chatRepository.updateTypingStatus(userId, isTyping);
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error updating typing status: $e'));
    }
  }

  Stream<bool> getTypingStatus(String userId) {
    return chatRepository.getTypingStatus(userId);
  }

  Stream<List<Conversation>> getConversations(String userId) {
    return chatRepository.getConversations(userId);
  }

  Future<void> markMessageAsRead(String chatRoomId, String messageId) async {
    try {
      await chatRepository.markMessageAsRead(chatRoomId, messageId);
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error marking message as read: $e'));
    }
  }

  Future<File?> pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      CroppedFile? croppedFile = await _cropper.cropImage(
        sourcePath: image.path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 100,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Image',
            toolbarColor: Colors.deepOrange,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: 'Crop Image',
          ),
        ],
      );
      if (croppedFile != null) {
        return File(croppedFile.path);
      }
    }
    return null;
  }

  Future<File?> pickVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      return File(video.path);
    }
    return null;
  }

  Future<File?> pickAudio() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result != null) {
      return File(result.files.single.path!);
    }
    return null;
  }

  Future<File?> pickDocument() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result != null) {
      return File(result.files.single.path!);
    }
    return null;
  }

  Future<void> sendMediaMessage({
    required String senderId,
    required String receiverId,
    required File file,
    required MessageType messageType,
    required Map<String, dynamic> args,
    String? caption,
  }) async {
    try {
      final messageId = generateMessageId(); // Use collision-resistant ID
      final message = Message(
        senderId: senderId,
        receiverId: receiverId,
        messageType: messageType,
        timestamp: Timestamp.now(),
        clientTimestamp: Timestamp.now(),
        messageId: messageId,
        clientMessageId: messageId, // Idempotency key
        caption: caption,
        messageStatus: MessageStatus.pending,
        isRead: false,
        isDelivered: false,
        isSent: false,
      );

      await chatRepository.sendMediaMessage(message, file, args).listen(
        (progress) async {
          if (isClosed) return;
          emit(ChatFileUploadProgress(messageId, progress.progress!));
                  if (progress.fileUrl != null) {
            emit(ChatLoaded());
          }
        },
        onError: (error) {
          if (isClosed) return;
          emit(ChatError('Error sending media message: $error'));
        },
      ).asFuture();
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error sending media message: $e'));
    }
  }

  Future<void> editMessage(
    String chatRoomId,
    String messageId, {
    String? newText,
    String? newCaption,
  }) async {
    try {
      await chatRepository.editMessage(
        chatRoomId,
        messageId,
        newText: newText,
        newCaption: newCaption,
      );
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error editing message: $e'));
    }
  }

  Future<void> deleteMessage(String chatRoomId, String messageId, {bool forEveryone = false}) async {
    try {
      await chatRepository.deleteMessage(chatRoomId, messageId, forEveryone: forEveryone);
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error deleting message: $e'));
    }
  }

  Future<void> retryFailedMessage(String messageId) async {
    try {
      await chatRepository.retryFailedMessage(messageId);
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error retrying message: $e'));
    }
  }

  Future<List<Message>> getFailedMessages() async {
    return await chatRepository.getFailedMessages();
  }

  Future<void> reactToMessage(
    String chatRoomId,
    String messageId,
    String reaction,
  ) async {
    try {
      await chatRepository.reactToMessage(chatRoomId, messageId, reaction);
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error reacting to message: $e'));
    }
  }

  Future<void> toggleStarMessage(
    String chatRoomId,
    String messageId,
    bool isStarred,
  ) async {
    try {
      await chatRepository.toggleStarMessage(chatRoomId, messageId, isStarred);
    } catch (e) {
      if (isClosed) return;
      emit(ChatError('Error starring message: $e'));
    }
  }

  Stream<List<Message>> getStarredMessages(String userId) {
    return chatRepository.getStarredMessages(userId);
  }
}
