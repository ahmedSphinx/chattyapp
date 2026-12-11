import 'package:animate_do/animate_do.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/routing/routes.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Search messages...',
            border: InputBorder.none,
            hintStyle: TextStyle(color: AppColor.white.withOpacity(0.7)),
          ),
          style: const TextStyle(color: AppColor.white),
          onChanged: (value) {
            setState(() {
              _searchQuery = value.trim();
              _isSearching = value.trim().isNotEmpty;
            });
          },
        ),
        actions: [
          if (_searchQuery.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                  _isSearching = false;
                });
              },
            ),
        ],
      ),
      body: _searchQuery.isEmpty ? _buildEmptyState() : _buildSearchResults(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: FadeIn(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search,
              size: 80,
              color: AppColor.textSecondary.withOpacity(0.5),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Search Messages',
              style: AppTextStyles.h3.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Type to search through all your messages',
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

  Widget _buildSearchResults() {
    return StreamBuilder<List<Message>>(
      stream: _searchMessages(_searchQuery),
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
                  'Error searching messages',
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
                    Icons.search_off,
                    size: 64,
                    color: AppColor.textSecondary.withOpacity(0.5),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'No messages found',
                    style: AppTextStyles.h3.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Try a different search term',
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
              child: _buildMessageTile(message),
            );
          },
        );
      },
    );
  }

  Widget _buildMessageTile(Message message) {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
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
              'receiverName': 'Chat',
              'receiverProfilePic': '',
            },
          );
        },
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Icon(
                    Icons.message,
                    size: 16,
                    color: AppColor.primary,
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
                  Text(
                    timeFormat.format(message.timestamp.toDate()),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),

              // Message content with highlighted search term
              _buildHighlightedText(message.text, _searchQuery),

              const SizedBox(height: AppSpacing.sm),

              // Footer
              Row(
                children: [
                  Icon(
                    isMe ? Icons.arrow_upward : Icons.arrow_downward,
                    size: 14,
                    color: isMe ? AppColor.primary : AppColor.accent,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    isMe ? 'You' : 'Them',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isMe ? AppColor.primary : AppColor.accent,
                      fontWeight: FontWeight.w600,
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

  Widget _buildHighlightedText(String text, String query) {
    if (query.isEmpty) {
      return Text(
        text,
        style: AppTextStyles.bodyMedium,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      );
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final index = lowerText.indexOf(lowerQuery);

    if (index == -1) {
      return Text(
        text,
        style: AppTextStyles.bodyMedium,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      );
    }

    return RichText(
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: AppTextStyles.bodyMedium.copyWith(color: AppColor.textPrimary),
        children: [
          TextSpan(text: text.substring(0, index)),
          TextSpan(
            text: text.substring(index, index + query.length),
            style: TextStyle(
              backgroundColor: AppColor.accent.withOpacity(0.3),
              fontWeight: FontWeight.bold,
              color: AppColor.primary,
            ),
          ),
          TextSpan(text: text.substring(index + query.length)),
        ],
      ),
    );
  }

  Stream<List<Message>> _searchMessages(String query) {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;

    if (query.isEmpty) {
      return Stream.value([]);
    }

    // Search in messages where user is sender or receiver
    return FirebaseFirestore.instance
        .collectionGroup('messages')
        .where('text', isGreaterThanOrEqualTo: query)
        .where('text', isLessThan: '$query\uf8ff')
        .orderBy('text')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) {
            try {
              return Message.fromMap(doc.data());
            } catch (e) {
              return null;
            }
          })
          .where((msg) => msg != null && (msg.senderId == currentUserId || msg.receiverId == currentUserId) && msg.text.toLowerCase().contains(query.toLowerCase()))
          .cast<Message>()
          .toList();
    });
  }
}
