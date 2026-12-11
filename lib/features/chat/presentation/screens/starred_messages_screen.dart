import 'package:animate_do/animate_do.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/routing/routes.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:chattyapp/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class StarredMessagesScreen extends StatelessWidget {
  const StarredMessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<AuthBloc>().state is AuthAuthenticated ? (context.read<AuthBloc>().state as AuthAuthenticated).user.uid : '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Starred Messages'),
        elevation: 0,
      ),
      body: StreamBuilder<List<Message>>(
        stream: context.read<ChatBloc>().getStarredMessages(currentUserId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppColor.error,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Error loading starred messages',
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          final messages = snapshot.data ?? [];

          if (messages.isEmpty) {
            return Center(
              child: FadeIn(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.star_border,
                      size: 80,
                      color: AppColor.textSecondary.withOpacity(0.5),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'No starred messages',
                      style: AppTextStyles.h3.copyWith(
                        color: AppColor.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Long press on any message\nand tap star to save it here',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColor.textSecondary.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.sm),
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final message = messages[index];
              return FadeInUp(
                duration: const Duration(milliseconds: 300),
                delay: Duration(milliseconds: index * 50),
                child: _buildStarredMessageTile(context, message, currentUserId),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStarredMessageTile(BuildContext context, Message message, String currentUserId) {
    final isMe = message.senderId == currentUserId;
    final dateFormat = DateFormat('MMM d, y');
    final timeFormat = DateFormat('h:mm a');

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: InkWell(
        onTap: () {
          // Navigate to the chat where this message is
          Navigator.pushNamed(
            context,
            Routes.chatScreen,
            arguments: {
              'receiverId': isMe ? message.receiverId : message.senderId,
              'receiverName': 'Chat', // You might want to fetch the actual name
            },
          );
        },
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with date and unstar button
              Row(
                children: [
                  Icon(
                    Icons.star,
                    size: 16,
                    color: AppColor.warning,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    dateFormat.format(message.timestamp.toDate()),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.star, color: AppColor.warning),
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      _unstarMessage(context, message);
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),

              // Message content
              _buildMessageContent(message),

              const SizedBox(height: AppSpacing.sm),

              // Footer with time
              Row(
                children: [
                  Text(
                    isMe ? 'You' : 'Them',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColor.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    '• ${timeFormat.format(message.timestamp.toDate())}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageContent(Message message) {
    switch (message.messageType) {
      case MessageType.text:
        return Text(
          message.text,
          style: AppTextStyles.bodyMedium,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        );

      case MessageType.image:
        return Row(
          children: [
            const Icon(Icons.image, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message.caption ?? 'Photo',
                style: AppTextStyles.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );

      case MessageType.video:
        return Row(
          children: [
            const Icon(Icons.videocam, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message.caption ?? 'Video',
                style: AppTextStyles.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );

      case MessageType.audio:
        return Row(
          children: [
            const Icon(Icons.mic, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Text(
              'Voice message',
              style: AppTextStyles.bodyMedium,
            ),
          ],
        );

      case MessageType.file:
      case MessageType.document:
        return Row(
          children: [
            const Icon(Icons.insert_drive_file, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message.caption ?? 'Document',
                style: AppTextStyles.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );

      default:
        return Text(
          'Message',
          style: AppTextStyles.bodyMedium,
        );
    }
  }

  void _unstarMessage(BuildContext context, Message message) {
    final chatId = _getChatId(message.senderId, message.receiverId);

    context.read<ChatBloc>().toggleStarMessage(chatId, message.messageId, false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Message unstarred'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            context.read<ChatBloc>().toggleStarMessage(chatId, message.messageId, true);
          },
        ),
      ),
    );
  }

  String _getChatId(String user1, String user2) {
    final ids = [user1, user2]..sort();
    return ids.join('_');
  }
}
