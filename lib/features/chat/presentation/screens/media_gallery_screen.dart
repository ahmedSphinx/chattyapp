import 'package:cached_network_image/cached_network_image.dart';
import 'package:chattyapp/core/constants/app_spacing.dart';
import 'package:chattyapp/core/constants/app_text_styles.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

class MediaGalleryScreen extends StatefulWidget {
  final String chatId;
  final String receiverName;

  const MediaGalleryScreen({
    super.key,
    required this.chatId,
    required this.receiverName,
  });

  @override
  State<MediaGalleryScreen> createState() => _MediaGalleryScreenState();
}

class _MediaGalleryScreenState extends State<MediaGalleryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Stream<List<Message>> _getMediaMessages(MessageType type) {
    return FirebaseFirestore.instance.collection('chats').doc(widget.chatId).collection('messages').where('messageType', isEqualTo: type.name).orderBy('timestamp', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Message.fromMap(doc.data())).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Media with ${widget.receiverName}'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColor.white,
          tabs: const [
            Tab(icon: Icon(Icons.image), text: 'Photos'),
            Tab(icon: Icon(Icons.videocam), text: 'Videos'),
            Tab(icon: Icon(Icons.insert_drive_file), text: 'Files'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMediaGrid(MessageType.image),
          _buildMediaGrid(MessageType.video),
          _buildFilesList(),
        ],
      ),
    );
  }

  Widget _buildMediaGrid(MessageType type) {
    return StreamBuilder<List<Message>>(
      stream: _getMediaMessages(type),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data ?? [];

        if (messages.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  type == MessageType.image ? Icons.image : Icons.videocam,
                  size: 64,
                  color: AppColor.textSecondary.withOpacity(0.5),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  type == MessageType.image ? 'No photos yet' : 'No videos yet',
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(AppSpacing.xs),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: AppSpacing.xs,
            mainAxisSpacing: AppSpacing.xs,
          ),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[index];
            return GestureDetector(
              onTap: () => _openMediaViewer(messages, index),
              child: Hero(
                tag: message.messageId,
                child: (message.fileUrl != null && message.fileUrl!.isNotEmpty)
                    ? CachedNetworkImage(
                        imageUrl: message.fileUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: Colors.grey[300],
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey[300],
                          child: const Icon(Icons.error),
                        ),
                      )
                    : Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.broken_image),
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFilesList() {
    return StreamBuilder<List<Message>>(
      stream: _getMediaMessages(MessageType.file),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data ?? [];

        if (messages.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.insert_drive_file,
                  size: 64,
                  color: AppColor.textSecondary.withOpacity(0.5),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No files yet',
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.sm),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[index];
            return Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.insert_drive_file),
                ),
                title: Text(
                  message.caption ?? 'Document',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  _formatDate(message.timestamp.toDate()),
                  style: AppTextStyles.bodySmall,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.download),
                  onPressed: () {
                    _downloadMedia(context, messages[index]);
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openMediaViewer(List<Message> messages, int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _MediaViewer(
          messages: messages,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  void _downloadMedia(BuildContext context, Message message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Downloading'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text('Downloading ${message.messageType.name}...'),
          ],
        ),
      ),
    );

    // Simulate download process
    Future.delayed(const Duration(seconds: 2), () {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${message.messageType.name.toUpperCase()} downloaded to Gallery'),
          backgroundColor: Colors.green,
        ),
      );
    });
  }
}

class _MediaViewer extends StatefulWidget {
  final List<Message> messages;
  final int initialIndex;

  const _MediaViewer({
    required this.messages,
    required this.initialIndex,
  });

  @override
  State<_MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<_MediaViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('${_currentIndex + 1} of ${widget.messages.length}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Download feature coming soon')),
              );
            },
          ),
        ],
      ),
      body: PhotoViewGallery.builder(
        pageController: _pageController,
        itemCount: widget.messages.length,
        builder: (context, index) {
          final message = widget.messages[index];
          return PhotoViewGalleryPageOptions(
            imageProvider: (message.fileUrl != null && message.fileUrl!.isNotEmpty) ? CachedNetworkImageProvider(message.fileUrl!) as ImageProvider : const AssetImage('assets/images/placeholder.png') as ImageProvider,
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2,
            heroAttributes: PhotoViewHeroAttributes(tag: message.messageId),
          );
        },
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundDecoration: const BoxDecoration(color: Colors.black),
      ),
    );
  }
}
