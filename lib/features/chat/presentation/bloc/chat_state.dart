import 'package:equatable/equatable.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:chattyapp/features/chat/domain/entities/conversation.dart';

abstract class ChatState extends Equatable {
  const ChatState();

  @override
  List<Object> get props => [];
}

class ChatInitial extends ChatState {}

class ChatLoading extends ChatState {}

/// Simple success state used when an operation completes without needing
/// to expose a payload (e.g. after media upload completes).
class ChatLoaded extends ChatState {}

class ChatMessagesLoaded extends ChatState {
  final List<Message> messages;
  const ChatMessagesLoaded(this.messages);

  @override
  List<Object> get props => [messages];
}

class ConversationsLoaded extends ChatState {
  final List<Conversation> conversations;
  const ConversationsLoaded(this.conversations);

  @override
  List<Object> get props => [conversations];
}

class ChatError extends ChatState {
  final String message;
  const ChatError(this.message);

  @override
  List<Object> get props => [message];
}

class ChatFileUploadProgress extends ChatState {
  final String messageId;
  final double progress;

  const ChatFileUploadProgress(this.messageId, this.progress);

  @override
  List<Object> get props => [messageId, progress];
}
