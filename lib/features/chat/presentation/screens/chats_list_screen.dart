import 'package:cached_network_image/cached_network_image.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:chattyapp/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/routing/routes.dart';
import '../../domain/entities/conversation.dart';

class ChatsListScreen extends StatefulWidget {
  const ChatsListScreen({super.key});

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  String _formatTimestamp(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return DateFormat('HH:mm').format(dateTime);
    } else if (messageDate == yesterday) {
      return 'Yesterday';
    } else if (now.difference(dateTime).inDays < 7) {
      return DateFormat('EEEE').format(dateTime);
    } else {
      return DateFormat('dd/MM/yy').format(dateTime);
    }
  }

  String _getMessagePreview(String message, String messageType) {
    if (messageType == 'image') {
      return '📷 Photo';
    } else if (messageType == 'video') {
      return '🎥 Video';
    } else if (messageType == 'audio') {
      return '🎵 Audio';
    } else if (messageType == 'document') {
      return '📄 Document';
    } else if (messageType == 'voice') {
      return '🎤 Voice message';
    }
    return message.length > 35 ? '${message.substring(0, 35)}...' : message;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Conversation>>(
      stream: context.read<ChatBloc>().getConversations(currentUserId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState();
        } else if (snapshot.hasError) {
          return _buildErrorState(snapshot.error.toString());
        } else if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          return _buildChatsList(snapshot.data!);
        } else {
          return _buildEmptyState();
        }
      },
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      itemCount: 8,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemBuilder: (context, index) => _buildShimmerItem(),
    );
  }

  Widget _buildShimmerItem() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColor.grey.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 120,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColor.grey.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 200,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColor.grey.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColor.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppColor.error.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Something went wrong',
              style: AppTextStyles.h4.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Unable to load your conversations',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: () => setState(() {}),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColor.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.chat_bubble_outline_rounded,
                size: 48,
                color: AppColor.primary.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'No conversations yet',
              style: AppTextStyles.h4.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Start a conversation with your friends\nand family',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, Routes.selectContactsScreen);
              },
              icon: const Icon(Icons.chat_rounded, color: AppColor.white),
              label: const Text('Start chatting', style: TextStyle(color: AppColor.white)),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatsList(List<Conversation> conversations) {
    return ListView.builder(
      itemCount: conversations.length,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemBuilder: (context, index) {
        final conversation = conversations[index];
        return _buildChatItem(conversation);
      },
    );
  }

  Widget _buildChatItem(Conversation conversation) {
    final timestamp = conversation.lastMessageTimestamp.toDate();
    final receiverId = conversation.participantIds.where((element) => element != currentUserId).first;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.pushNamed(context, Routes.chatScreen, arguments: {
          'receiverId': receiverId,
          'receiverName': conversation.otherParticipantName,
          'receiverProfilePic': conversation.otherParticipantProfilePic,
        });
      },
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _showChatOptions(conversation);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            // Avatar with online indicator
            Stack(
              children: [
                Hero(
                  tag: 'avatar_$receiverId',
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.primary.withOpacity(0.1),
                        width: 2,
                      ),
                    ),
                    child: ClipOval(
                      child: conversation.otherParticipantProfilePic.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: conversation.otherParticipantProfilePic,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: AppColor.grey.withOpacity(0.2),
                                child: const Icon(Icons.person, color: AppColor.grey),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: AppColor.primary.withOpacity(0.1),
                                child: Text(
                                  conversation.otherParticipantName[0].toUpperCase(),
                                  style: AppTextStyles.h3.copyWith(color: AppColor.primary),
                                ),
                              ),
                            )
                          : Container(
                              color: AppColor.primary.withOpacity(0.1),
                              child: Text(
                                conversation.otherParticipantName[0].toUpperCase(),
                                style: AppTextStyles.h3.copyWith(color: AppColor.primary),
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            // Chat details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Hero(
                          tag: 'name_$receiverId',
                          child: Material(
                            color: Colors.transparent,
                            child: Text(
                              conversation.otherParticipantName,
                              style: AppTextStyles.bodyLarge.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColor.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTimestamp(timestamp),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _getMessagePreview(conversation.lastMessage, 'text'),
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColor.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showChatOptions(Conversation conversation) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColor.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundImage: conversation.otherParticipantProfilePic.isNotEmpty ? CachedNetworkImageProvider(conversation.otherParticipantProfilePic) : null,
                  child: conversation.otherParticipantProfilePic.isEmpty
                      ? Text(
                          conversation.otherParticipantName[0].toUpperCase(),
                          style: AppTextStyles.h3.copyWith(color: AppColor.primary),
                        )
                      : null,
                ),
                title: Text(
                  conversation.otherParticipantName,
                  style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Tap for more options',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColor.textSecondary),
                ),
              ),
              const Divider(),
              _buildOptionItem(Icons.archive_outlined, 'Archive chat', () {
                Navigator.pop(context);
              }),
              _buildOptionItem(Icons.volume_off_outlined, 'Mute notifications', () {
                Navigator.pop(context);
              }),
              _buildOptionItem(Icons.push_pin_outlined, 'Pin chat', () {
                Navigator.pop(context);
              }),
              _buildOptionItem(Icons.delete_outline, 'Delete chat', () {
                Navigator.pop(context);
              }, isDestructive: true),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionItem(IconData icon, String title, VoidCallback onTap, {bool isDestructive = false}) {
    return ListTile(
      leading: Icon(
        icon,
        color: isDestructive ? AppColor.error : AppColor.textSecondary,
      ),
      title: Text(
        title,
        style: AppTextStyles.bodyMedium.copyWith(
          color: isDestructive ? AppColor.error : AppColor.textPrimary,
        ),
      ),
      onTap: onTap,
    );
  }
}
