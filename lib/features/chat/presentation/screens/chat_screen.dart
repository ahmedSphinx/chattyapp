import 'dart:async'; // For Timer
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:chattyapp/core/routing/routes.dart';
import 'package:chattyapp/core/theme/app_colors.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';
import 'package:chattyapp/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:chattyapp/features/chat/presentation/bloc/chat_state.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart'; // Added for temporary file path
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:intl/intl.dart'; // Added for DateFormat
import 'package:chattyapp/features/calls/presentation/screens/calling_screen.dart'; // Added for CallsScreen and CallType

import '../../../../core/services/app_logging_service.dart';
import '../../../calls/domain/entities/call.dart';
import '../widgets/audio_player_widget.dart';
import '../widgets/video_player_widget.dart';
import '../widgets/emoji_picker_widget.dart';

class UserReactionDetails {
  final String name;
  final String? profilePic;

  UserReactionDetails({required this.name, this.profilePic});
}

class ChatScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final String otherParticipantProfilePic;

  const ChatScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
    required this.otherParticipantProfilePic,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  List<Message> _messages = []; // Added to store messages
  Message? _replyMessage;
  final ScrollController _scrollController = ScrollController();

  bool _isMultiSelectMode = false;
  final Set<String> _selectedMessageIds = {};

  bool _isRecording = false;
  bool _isPaused = false;
  int _recordDuration = 0;
  Timer? _timer;
  final _audioRecorder = AudioRecorder();
  String? _audioPath;

  Timer? _debounceTimer;
  bool _showEmojiPicker = false;

  final List<String> _emojis = ['👍', '❤️', '😂', '😢', '😡', '🙏'];

  final Map<String, double> _uploadProgress = {}; // Added for file upload progress

  String _getChatRoomId(String user1Id, String user2Id) {
    List<String> ids = [user1Id, user2Id];
    ids.sort();
    return ids.join('_');
  }

  String getFileNameFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final pathSegments = uri.pathSegments;
      if (pathSegments.isNotEmpty) {
        final encodedPath = pathSegments.last;
        final decodedPath = Uri.decodeComponent(encodedPath);
        final fileName = decodedPath.split('/').last;
        return fileName.split('?').first;
      }
      return 'Document';
    } catch (e) {
      return 'Document';
    }
  }

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_onMessageChanged);
    context.read<ChatBloc>().getMessagesAndEmit(_firebaseAuth.currentUser!.uid, widget.receiverId);
  }

  void _onMessageChanged() {
    _debounceTimer?.cancel(); // Cancel previous timer
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      final currentUserId = _firebaseAuth.currentUser!.uid;
      final isTyping = _messageController.text.isNotEmpty;

      // Update typing status for the current user
      context.read<ChatBloc>().updateTypingStatus(currentUserId, isTyping);
    });
  }

  @override
  void dispose() {
    _messageController.removeListener(_onMessageChanged);
    _messageController.dispose();
    _timer?.cancel();
    _debounceTimer?.cancel(); // Dispose debounce timer
    _audioRecorder.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    if (_messageController.text.isNotEmpty) {
      final messageId = generateMessageId(); // Use collision-resistant ID
      final message = Message(
        senderId: _firebaseAuth.currentUser!.uid,
        receiverId: widget.receiverId,
        text: _messageController.text.trim(),
        timestamp: Timestamp.now(),
        clientTimestamp: Timestamp.now(),
        messageType: MessageType.text,
        messageId: messageId,
        clientMessageId: messageId, // Idempotency key
        messageStatus: MessageStatus.pending,
        isRead: false,
        isDelivered: false,
        isSent: false,
        fileUrl: null,
        caption: null,
        repliedTo: _replyMessage?.text,
        repliedToMessageId: _replyMessage?.messageId,
        repliedToSenderId: _replyMessage?.senderId,
      );
      context.read<ChatBloc>().sendMessage(
        message,
        {
          'lastMessage': message.text,
          'lastMessageTimestamp': message.timestamp,
          'participantIds': [_firebaseAuth.currentUser!.uid, widget.receiverId]
        },
      );
      _messageController.clear();
      setState(() {
        _replyMessage = null;
      });
    }
  }

  Future<void> _startRecording() async {
    try {
      if (await Permission.microphone.request().isGranted) {
        final directory = await getTemporaryDirectory();
        final path = '${directory.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';

        await _audioRecorder.start(const RecordConfig(), path: path);
        setState(() {
          _isRecording = true;
          _recordDuration = 0;
          _audioPath = path;
        });
        _startTimer();
      }
    } catch (e) {
      AppLogging.logError('Error starting recording: $e');
    }
  }

  Future<void> _pauseRecording() async {
    _timer?.cancel();
    await _audioRecorder.pause();
    setState(() {
      _isPaused = true;
    });
  }

  Future<void> _resumeRecording() async {
    _startTimer();
    await _audioRecorder.resume();
    setState(() {
      _isPaused = false;
    });
  }

  Future<void> _stopRecording() async {
    _timer?.cancel();
    final path = await _audioRecorder.stop();
    setState(() {
      _isRecording = false;
      _isPaused = false;
      _audioPath = path;
    });
    if (_audioPath != null) {
      _sendVoiceMessage();
    }
  }

  Future<void> _cancelRecording() async {
    _timer?.cancel();
    await _audioRecorder.stop();
    if (_audioPath != null) {
      final file = File(_audioPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }
    setState(() {
      _isRecording = false;
      _isPaused = false;
      _recordDuration = 0;
      _audioPath = null;
    });
  }

  Future<void> _sendVoiceMessage() async {
    if (_audioPath == null) return;

    try {
      final currentUserId = _firebaseAuth.currentUser!.uid;
      final file = File(_audioPath!);

      // Use the repository's sendMediaMessage which handles upload properly
      // Don't upload here - let the repository handle it with proper offline support
      context.read<ChatBloc>().sendMediaMessage(
        senderId: currentUserId,
        receiverId: widget.receiverId,
        file: file,
        messageType: MessageType.audio,
        caption: null,
        args: {
          'lastMessage': 'Voice Message',
          'lastMessageTimestamp': Timestamp.now(),
          'participantIds': [currentUserId, widget.receiverId]
        },
      );

      // Reset recording state
      setState(() {
        _isRecording = false;
        _isPaused = false;
        _recordDuration = 0;
        _audioPath = null;
      });
    } catch (e) {
      AppLogging.logError('Error sending voice message: $e');
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _recordDuration++;
      });
    });
  }

  IconData _getMessageStatusIcon(Message message) {
    switch (message.messageStatus) {
      case MessageStatus.read:
        return Icons.done_all; // Double checkmark, blue for read
      case MessageStatus.delivered:
        return Icons.done_all; // Double checkmark, grey for delivered
      case MessageStatus.sent:
        return Icons.done; // Single checkmark for sent
      case MessageStatus.sending:
        return Icons.access_time; // Clock icon for sending
      case MessageStatus.pending:
        return Icons.access_time; // Clock icon for pending
      case MessageStatus.failed:
        return Icons.error_outline; // Error icon for failed
    }
  }

  Color _getMessageStatusColor(Message message) {
    switch (message.messageStatus) {
      case MessageStatus.read:
        return Colors.blue;
      case MessageStatus.delivered:
        return Colors.grey;
      case MessageStatus.sent:
        return Colors.grey;
      case MessageStatus.sending:
      case MessageStatus.pending:
        return Colors.grey.withOpacity(0.5);
      case MessageStatus.failed:
        return Colors.red;
    }
  }

  void _showRetryDialog(Message message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Message Failed'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(
              message.canRetry ? 'This message failed to send. Would you like to retry?' : 'This message failed to send after multiple attempts.',
            ),
            if (!message.canRetry)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'You can delete this message and try again.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (message.canRetry)
            ElevatedButton(
              onPressed: () {
                context.read<ChatBloc>().retryFailedMessage(message.messageId);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Retrying message...')),
                );
              },
              child: const Text('Retry'),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteMessage(message);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageFooter(Message message, bool isMe) {
    final time = DateFormat('HH:mm').format(message.timestamp.toDate());
    final isFailed = message.messageStatus == MessageStatus.failed;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Show "edited" indicator if message was edited
        if (message.wasEdited) ...[
          Text(
            'edited',
            style: TextStyle(
              fontSize: 10,
              fontStyle: FontStyle.italic,
              color: AppColor.textPrimary.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(width: 4),
        ],
        Text(
          time,
          style: TextStyle(
            fontSize: 10,
            color: isMe ? AppColor.textPrimary.withValues(alpha: 0.7) : AppColor.textPrimary.withValues(alpha: 0.7),
          ),
        ),
        if (isMe) ...[
          const SizedBox(width: 4),
          GestureDetector(
            onTap: isFailed ? () => _showRetryDialog(message) : null,
            child: Icon(
              _getMessageStatusIcon(message),
              size: 14,
              color: _getMessageStatusColor(message),
            ),
          ),
        ],
        _buildReactionsDisplay(message),
      ],
    );
  }

  Widget _buildMessageContent(Message message, bool isMe) {
    // Handle deleted messages
    if (message.wasDeleted && message.deletedForEveryone) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.block, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Text(
              'This message was deleted',
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    final isReplying = message.repliedTo != null;

    return Column(
      crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (isReplying)
          Container(
            padding: const EdgeInsets.all(8),
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.repliedToSenderId == _firebaseAuth.currentUser!.uid ? 'You' : widget.receiverName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  message.repliedTo!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        _buildMessage(message, isMe),
      ],
    );
  }

  Widget _buildMessage(Message message, bool isMe) {
    switch (message.messageType) {
      case MessageType.text:
        return Text(
          message.text,
          style: TextStyle(
            color: isMe ? AppColor.textPrimary : AppColor.textPrimary,
          ),
        );
      case MessageType.image:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () {
                if (message.fileUrl != null) {
                  showDialog(
                    context: context,
                    builder: (context) => Dialog(
                      child: CachedNetworkImage(
                        imageUrl: message.fileUrl!,
                        placeholder: (context, url) => const CircularProgressIndicator(),
                        errorWidget: (context, url, error) => const Icon(Icons.error),
                      ),
                    ),
                  );
                }
              },
              child: CachedNetworkImage(
                imageUrl: message.fileUrl!,
                placeholder: (context, url) => const CircularProgressIndicator(),
                errorWidget: (context, url, error) => const Icon(Icons.error),
                width: 200,
                height: 200,
                fit: BoxFit.cover,
              ),
            ),
            if (message.caption != null && message.caption!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  message.caption!,
                  style: TextStyle(
                    color: isMe ? AppColor.textPrimary : AppColor.textPrimary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        );
      case MessageType.video:
        return SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          child: VideoPlayerWidget(videoUrl: message.fileUrl!),
        );
      case MessageType.audio:
        return AudioPlayerWidget(audioUrl: message.fileUrl!, isMe: isMe);
      case MessageType.file:
      case MessageType.document:
        return GestureDetector(
          onTap: () {
            if (message.fileUrl != null) {
              OpenFilex.open(message.fileUrl!); // Open the file
            }
          },
          child: Container(
            width: MediaQuery.of(context).size.width * 0.5,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.insert_drive_file, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message.fileUrl != null ? getFileNameFromUrl(message.fileUrl!) : 'Document',
                    maxLines: 8,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.blue),
                  ),
                ),
              ],
            ),
          ),
        );
      case MessageType.call:
        return Text('call');
      case MessageType.vidoecall:
        return Text('vidoecall');
    }
  }

  void _showEmojiReactionDialog(Message message) {
    final currentUserId = _firebaseAuth.currentUser!.uid;
    final chatRoomId = _getChatRoomId(currentUserId, widget.receiverId);

    showDialog(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('React to message'),
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _emojis.map((emoji) {
                  return GestureDetector(
                    onTap: () {
                      context.read<ChatBloc>().reactToMessage(chatRoomId, message.messageId, emoji);
                      Navigator.pop(context);
                    },
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildReactionsDisplay(Message message) {
    if (message.reactions == null || message.reactions!.isEmpty) {
      return const SizedBox.shrink();
    }

    // Group reactions by emoji
    final Map<String, List<String>> reactionsByEmoji = {};
    message.reactions!.forEach((userId, reactionData) {
      final emoji = reactionData['emoji'] as String;
      /*   if (!reactionsByEmoji.containsKey(emoji)) {
        reactionsByEmoji[emoji] = [];
      } */
      reactionsByEmoji.putIfAbsent(emoji, () => []).add(userId);
    });

    return FutureBuilder<Map<String, UserReactionDetails>>(
      future: _fetchUserReactionDetails(message.reactions!.keys.toList()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink(); // Or a small loading indicator
        }
        if (snapshot.hasError) {
          AppLogging.logError('Error fetching user names for reactions: ${snapshot.error}');
          return const SizedBox.shrink();
        }

        return GestureDetector(
          // Make the reaction display tappable
          onTap: () {
            _showWhoReactedBottomSheet(message);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Row(
              children: reactionsByEmoji.entries.map((entry) {
                final emoji = entry.key;
                final userIds = entry.value;
                final count = userIds.length;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: Text(
                    '$emoji ${count > 1 ? count : ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Future<Map<String, UserReactionDetails>> _fetchUserReactionDetails(List<String> userIds) async {
    final Map<String, UserReactionDetails> userDetails = {};
    for (final userId in userIds) {
      final user = await context.read<AuthBloc>().getUserData(userId);
      if (user != null) {
        userDetails[userId] = UserReactionDetails(name: user.name, profilePic: user.profilePicUrl);
      } else {
        userDetails[userId] = UserReactionDetails(name: 'Unknown', profilePic: null);
      }
    }
    return userDetails;
  }

  void _showWhoReactedBottomSheet(Message message) {
    if (message.reactions == null || message.reactions!.isEmpty) {
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return FutureBuilder<Map<String, UserReactionDetails>>(
          future: _fetchUserReactionDetails(message.reactions!.keys.toList()),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }

            final userDetailsMap = snapshot.data ?? {};

            final List<Widget> reactionWidgets = [];

            final Map<String, List<Map<String, dynamic>>> groupedReactions = {};
            message.reactions!.forEach((userId, reactionData) {
              final emoji = reactionData['emoji'] as String;
              final timestamp = reactionData['timestamp'] as Timestamp;
              final userDetail = userDetailsMap[userId];

              groupedReactions.putIfAbsent(emoji, () => []).add({
                'userId': userId,
                'emoji': emoji,
                'timestamp': timestamp,
                'name': userDetail?.name ?? 'Unknown',
                'profilePic': userDetail?.profilePic,
              });
            });

            groupedReactions.forEach((emoji, reactions) {
              reactionWidgets.add(
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Text(emoji, style: const TextStyle(fontSize: 28)),
                ),
              );
              for (var reactionInfo in reactions) {
                final name = reactionInfo['name'] as String;
                final timestamp = reactionInfo['timestamp'] as Timestamp;
                final profilePicUrl = reactionInfo['profilePic'] as String?;
                final formattedTime = DateFormat('yyyyy.MMMM.dd GGG hh:mm aaa').format(timestamp.toDate());

                reactionWidgets.add(
                  ListTile(
                    leading: CircleAvatar(
                      backgroundImage: profilePicUrl != null && profilePicUrl.isNotEmpty ? CachedNetworkImageProvider(profilePicUrl) : null,
                      child: profilePicUrl == null || profilePicUrl.isEmpty ? const Icon(Icons.person) : null,
                    ),
                    title: Text(name, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColor.whiteOrNot(Theme.of(context).brightness))),
                    trailing: Text(emoji, style: const TextStyle(fontSize: 18)),
                    subtitle: Text(formattedTime),
                  ),
                );
              }
            });

            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: reactionWidgets,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReplyPreview() {
    if (_replyMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _replyMessage!.senderId == _firebaseAuth.currentUser!.uid ? 'You' : widget.receiverName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  _replyMessage!.text,
                  style: TextStyle(fontSize: 14, color: AppColor.whiteOrNot(Theme.of(context).brightness)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              setState(() {
                _replyMessage = null;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMultiSelectActionBar() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      color: Colors.grey[200],
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: _exitMultiSelectMode,
          ),
          Text('${_selectedMessageIds.length} selected'),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.star),
            tooltip: 'Star',
            onPressed: _starSelectedMessages,
          ),
          IconButton(
            icon: const Icon(Icons.forward),
            tooltip: 'Forward',
            onPressed: _forwardSelectedMessages,
          ),
          IconButton(
            icon: const Icon(Icons.copy),
            tooltip: 'Copy',
            onPressed: _copySelectedMessages,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Delete',
            onPressed: _deleteSelectedMessages,
          ),
        ],
      ),
    );
  }

  void _sendLocation() async {
    try {
      // In a real app, you would get actual location coordinates
      // For now, we'll send a placeholder location message
      final messageId = generateMessageId();
      final message = Message(
        senderId: _firebaseAuth.currentUser!.uid,
        receiverId: widget.receiverId,
        text: '📍 Location shared',
        timestamp: Timestamp.now(),
        clientTimestamp: Timestamp.now(),
        messageType: MessageType.text,
        messageId: messageId,
        clientMessageId: messageId,
        messageStatus: MessageStatus.pending,
        isRead: false,
        isDelivered: false,
        isSent: false,
        fileUrl: null,
        caption: 'Current location',
        repliedTo: _replyMessage?.text,
        repliedToMessageId: _replyMessage?.messageId,
        repliedToSenderId: _replyMessage?.senderId,
      );

      context.read<ChatBloc>().sendMessage(
        message,
        {
          'lastMessage': 'Location',
          'lastMessageTimestamp': message.timestamp,
          'participantIds': [_firebaseAuth.currentUser!.uid, widget.receiverId]
        },
      );

      setState(() {
        _replyMessage = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send location: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: StreamBuilder<bool>(
              stream: context.read<ChatBloc>().getTypingStatus(widget.receiverId),
              builder: (context, typingSnapshot) {
                final isTyping = typingSnapshot.data ?? false;
                return StreamBuilder<bool>(
                  stream: context.read<AuthBloc>().getOnlineStatus(widget.receiverId),
                  builder: (context, onlineSnapshot) {
                    final isOnline = onlineSnapshot.data ?? false;
                    return Row(
                      children: [
                        Hero(
                          tag: 'avatar_${widget.receiverId}',
                          child: CircleAvatar(
                            backgroundImage: widget.otherParticipantProfilePic.isNotEmpty ? CachedNetworkImageProvider(widget.otherParticipantProfilePic) : null,
                            child: widget.otherParticipantProfilePic.isEmpty
                                ? Text(
                                    widget.receiverName[0].toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Hero(
                              tag: 'name_${widget.receiverId}',
                              child: Text(
                                widget.receiverName,
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColor.white),
                              ),
                            ),
                            if (isTyping)
                              Text(
                                'typing...',
                                style: TextStyle(fontSize: 12, color: AppColor.white.withValues(alpha: 0.5)),
                              )
                            else if (isOnline)
                              Text(
                                'online',
                                style: TextStyle(fontSize: 12, color: AppColor.white.withValues(alpha: 0.5)),
                              )
                            else
                              StreamBuilder<int?>(
                                stream: context.read<AuthBloc>().getLastSeen(widget.receiverId),
                                builder: (context, lastSeenSnapshot) {
                                  final lastSeen = lastSeenSnapshot.data != null ? DateTime.fromMillisecondsSinceEpoch(lastSeenSnapshot.data!) : null;
                                  if (lastSeen != null) {
                                    return Text(
                                      'last seen ${lastSeen.hour}:${lastSeen.minute}', // Basic format
                                      style: TextStyle(fontSize: 14, color: AppColor.white.withValues(alpha: 0.7)),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            actions: [
              IconButton(icon: const Icon(Icons.video_call), onPressed: _makeVideoCall),
              IconButton(icon: const Icon(Icons.call), onPressed: _makeAudioCall),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  switch (value) {
                    case 'media':
                      _openMediaGallery();
                      break;
                    case 'disappearing':
                      _openDisappearingMessages();
                      break;
                    case 'schedule':
                      _openScheduleMessage();
                      break;
                    case 'block':
                      _openBlockReport();
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'media',
                    child: Row(
                      children: [
                        Icon(Icons.photo_library),
                        SizedBox(width: 12),
                        Text('Media Gallery'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'disappearing',
                    child: Row(
                      children: [
                        Icon(Icons.timer),
                        SizedBox(width: 12),
                        Text('Disappearing Messages'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'schedule',
                    child: Row(
                      children: [
                        Icon(Icons.schedule_send),
                        SizedBox(width: 12),
                        Text('Schedule Message'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'block',
                    child: Row(
                      children: [
                        Icon(Icons.block, color: AppColor.error),
                        SizedBox(width: 12),
                        Text('Block & Report'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: BlocConsumer<ChatBloc, ChatState>(
                  listener: (context, state) {
                    if (state is ChatMessagesLoaded) {
                      setState(() {
                        _messages = state.messages;
                      });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (_scrollController.hasClients) {
                          _scrollController.animateTo(
                            0.0,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      });
                    }
                  },
                  builder: (context, state) {
                    if (state is ChatInitial && _messages.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (state is ChatLoading && _messages.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (state is ChatError) {
                      return Center(child: Text('Error: ${state.message}'));
                    }

                    // Mark messages as read
                    final currentUserId = _firebaseAuth.currentUser!.uid;
                    final chatRoomId = _getChatRoomId(currentUserId, widget.receiverId);
                    for (var message in _messages) {
                      if (message.receiverId == currentUserId && !message.isRead) {
                        context.read<ChatBloc>().markMessageAsRead(chatRoomId, message.messageId);
                      }
                    }

                    return ListView.builder(
                      controller: _scrollController,
                      reverse: true,
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[_messages.length - 1 - index];
                        final isMe = message.senderId == _firebaseAuth.currentUser!.uid;
                        final isSelected = _selectedMessageIds.contains(message.messageId);
                        return InkWell(
                          onTap: () {
                            if (_isMultiSelectMode) {
                              setState(() {
                                if (isSelected) {
                                  _selectedMessageIds.remove(message.messageId);
                                  if (_selectedMessageIds.isEmpty) {
                                    _isMultiSelectMode = false;
                                  }
                                } else {
                                  _selectedMessageIds.add(message.messageId);
                                }
                              });
                            }
                          },
                          onLongPress: () {
                            if (!_isMultiSelectMode) {
                              setState(() {
                                _isMultiSelectMode = true;
                                _selectedMessageIds.add(message.messageId);
                              });
                            }
                          },
                          child: Stack(
                            children: [
                              Align(
                                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isMe ? AppColor.sentMessage : AppColor.receivedMessage,
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(16),
                                      topRight: const Radius.circular(16),
                                      bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
                                      bottomRight: isMe ? Radius.zero : const Radius.circular(16),
                                    ),
                                    border: isSelected ? Border.all(color: Colors.blue, width: 2) : null,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 5,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                    children: [
                                      _buildMessageContent(message, isMe),
                                      const SizedBox(height: 4),
                                      _buildMessageFooter(message, isMe),
                                    ],
                                  ),
                                ),
                              ),
                              if (_isMultiSelectMode)
                                Positioned(
                                  top: 0,
                                  right: isMe ? 0 : null,
                                  left: isMe ? null : 0,
                                  child: Checkbox(
                                    value: isSelected,
                                    onChanged: (bool? value) {
                                      setState(() {
                                        if (value == true) {
                                          _selectedMessageIds.add(message.messageId);
                                        } else {
                                          _selectedMessageIds.remove(message.messageId);
                                          if (_selectedMessageIds.isEmpty) {
                                            _isMultiSelectMode = false;
                                          }
                                        }
                                      });
                                    },
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              _buildReplyPreview(),
              if (_isMultiSelectMode)
                _buildMultiSelectActionBar()
              else if (_isRecording)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        onPressed: _cancelRecording,
                      ),
                      Expanded(
                        child: Text(
                          '${_recordDuration ~/ 60}:${(_recordDuration % 60).toString().padLeft(2, '0')}',
                          style: const TextStyle(fontSize: 16, color: Colors.black),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      IconButton(
                        icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause, color: Colors.blue),
                        onPressed: _isPaused ? _resumeRecording : _pauseRecording,
                      ),
                      const SizedBox(width: 8),
                      FloatingActionButton(
                        heroTag: 'chat_send_fab_${widget.receiverId}',
                        onPressed: _stopRecording, // This will eventually call _sendVoiceMessage
                        backgroundColor: Theme.of(context).primaryColor,
                        child: const Icon(Icons.send, color: AppColor.white),
                      ),
                    ],
                  ),
                )
              else
                _buildMessageInputArea(),
            ],
          ),
        ),
        // Emoji picker overlay
        if (_showEmojiPicker)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: EmojiPickerWidget(
              onEmojiSelected: (emoji) {
                _messageController.text += emoji;
                setState(() {
                  _showEmojiPicker = false;
                });
              },
              onClose: () {
                setState(() {
                  _showEmojiPicker = false;
                });
              },
            ),
          ),
      ],
    );
  }

  Widget _buildMessageInputArea() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasText = _messageController.text.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.grey[50],
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Attachment button
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _showMediaPickerOptions,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  child: Icon(
                    Icons.add_rounded,
                    color: AppColor.primary,
                    size: 26,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            // Text input
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[800] : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                    width: 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Emoji button
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 4),
                      child: IconButton(
                        icon: Icon(
                          Icons.emoji_emotions_outlined,
                          color: AppColor.textSecondary,
                          size: 24,
                        ),
                        onPressed: () {
                          setState(() {
                            _showEmojiPicker = !_showEmojiPicker;
                          });
                        },
                        splashRadius: 20,
                      ),
                    ),
                    // Text field
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        maxLines: null,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Message',
                          hintStyle: TextStyle(
                            color: AppColor.textSecondary,
                            fontSize: 16,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 10,
                          ),
                        ),
                        onChanged: (value) {
                          setState(() {});
                        },
                      ),
                    ),
                    // Camera button (when no text)
                    if (!hasText)
                      Padding(
                        padding: const EdgeInsets.only(right: 4, bottom: 4),
                        child: IconButton(
                          icon: Icon(
                            Icons.camera_alt_rounded,
                            color: AppColor.textSecondary,
                            size: 24,
                          ),
                          onPressed: () => _pickAndSendMedia(MessageType.image),
                          splashRadius: 20,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Send/Mic button with animation
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              child: Material(
                color: AppColor.primary,
                borderRadius: BorderRadius.circular(24),
                child: InkWell(
                  onTap: hasText ? _sendMessage : _startRecording,
                  onLongPress: hasText ? null : _startRecording,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: child,
                      ),
                      child: Icon(
                        hasText ? Icons.send_rounded : Icons.mic_rounded,
                        key: ValueKey(hasText),
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMediaPickerOptions() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildMediaOption(
                        icon: Icons.image_rounded,
                        label: 'Gallery',
                        color: Colors.purple,
                        onTap: () {
                          Navigator.pop(context);
                          _pickAndSendMedia(MessageType.image);
                        },
                      ),
                      _buildMediaOption(
                        icon: Icons.camera_alt_rounded,
                        label: 'Camera',
                        color: Colors.pink,
                        onTap: () {
                          Navigator.pop(context);
                          _pickAndSendMedia(MessageType.image);
                        },
                      ),
                      _buildMediaOption(
                        icon: Icons.videocam_rounded,
                        label: 'Video',
                        color: Colors.red,
                        onTap: () {
                          Navigator.pop(context);
                          _pickAndSendMedia(MessageType.video);
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildMediaOption(
                        icon: Icons.insert_drive_file_rounded,
                        label: 'Document',
                        color: Colors.indigo,
                        onTap: () {
                          Navigator.pop(context);
                          _pickAndSendMedia(MessageType.document);
                        },
                      ),
                      _buildMediaOption(
                        icon: Icons.headphones_rounded,
                        label: 'Audio',
                        color: Colors.orange,
                        onTap: () {
                          Navigator.pop(context);
                          _pickAndSendMedia(MessageType.audio);
                        },
                      ),
                      _buildMediaOption(
                        icon: Icons.location_on_rounded,
                        label: 'Location',
                        color: Colors.green,
                        onTap: () {
                          Navigator.pop(context);
                          _sendLocation();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMediaOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: AppColor.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _makeVideoCall() {
    Navigator.push(context, MaterialPageRoute(builder: (context) => CallsScreen(receiverId: widget.receiverId, receiverName: widget.receiverName, callType: CallType.video)));
  }

  void _makeAudioCall() {
    Navigator.push(context, MaterialPageRoute(builder: (context) => CallsScreen(receiverId: widget.receiverId, receiverName: widget.receiverName, callType: CallType.audio)));
  }

  void _showLongPressOptions(Message message, bool isMe) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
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
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.emoji_emotions_rounded, color: Colors.amber),
                  ),
                  title: const Text('React to message'),
                  onTap: () {
                    Navigator.pop(context);
                    _showEmojiReactionDialog(message);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.reply_rounded, color: Colors.blue),
                  ),
                  title: const Text('Reply'),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _replyMessage = message;
                    });
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.purple.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.copy_rounded, color: Colors.purple),
                  ),
                  title: const Text('Copy'),
                  onTap: () {
                    Navigator.pop(context);
                    Clipboard.setData(ClipboardData(text: message.text));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Message copied')),
                    );
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.star_rounded, color: Colors.orange),
                  ),
                  title: const Text('Star message'),
                  onTap: () {
                    Navigator.pop(context);
                    final chatRoomId = _getChatRoomId(message.senderId, message.receiverId);
                    context.read<ChatBloc>().toggleStarMessage(chatRoomId, message.messageId, true);
                  },
                ),
                if (isMe && (message.messageType == MessageType.text || message.messageType == MessageType.image))
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.edit_rounded, color: Colors.green),
                    ),
                    title: const Text('Edit'),
                    onTap: () {
                      Navigator.pop(context);
                      _editMessage(message);
                    },
                  ),
                if (isMe)
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.delete_rounded, color: Colors.red),
                    ),
                    title: const Text('Delete', style: TextStyle(color: Colors.red)),
                    onTap: () {
                      Navigator.pop(context);
                      _deleteMessage(message);
                    },
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _editMessage(Message message) async {
    final TextEditingController editController = TextEditingController();
    if (message.messageType == MessageType.text) {
      editController.text = message.text;
    } else if (message.messageType == MessageType.image && message.caption != null) {
      editController.text = message.caption!;
    }

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Edit Message'),
          content: TextField(
            controller: editController,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Edit your message...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newContent = editController.text.trim();
                if (newContent.isNotEmpty) {
                  final chatRoomId = _getChatRoomId(message.senderId, message.receiverId);
                  if (message.messageType == MessageType.text) {
                    await context.read<ChatBloc>().editMessage(chatRoomId, message.messageId, newText: newContent);
                  } else if (message.messageType == MessageType.image) {
                    await context.read<ChatBloc>().editMessage(chatRoomId, message.messageId, newCaption: newContent);
                  }
                }
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _deleteMessage(Message message) async {
    final isMe = message.senderId == _firebaseAuth.currentUser!.uid;

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Delete Message'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('How would you like to delete this message?'),
              const SizedBox(height: 16),
              if (isMe) ...[
                ListTile(
                  leading: const Icon(Icons.person, color: Colors.grey),
                  title: const Text('Delete for me'),
                  subtitle: const Text('Only you won\'t see this message'),
                  onTap: () async {
                    final chatRoomId = _getChatRoomId(message.senderId, message.receiverId);
                    await context.read<ChatBloc>().deleteMessage(chatRoomId, message.messageId);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.people, color: Colors.red),
                  title: const Text('Delete for everyone', style: TextStyle(color: Colors.red)),
                  subtitle: const Text('This message will be deleted for all participants'),
                  onTap: () async {
                    final chatRoomId = _getChatRoomId(message.senderId, message.receiverId);
                    await context.read<ChatBloc>().deleteMessage(chatRoomId, message.messageId, forEveryone: true);
                    // Delete file from storage if it exists
                    if (message.fileUrl != null && message.fileUrl!.isNotEmpty && message.messageType != MessageType.text) {
                      try {
                        await FirebaseStorage.instance.refFromURL(message.fileUrl!).delete();
                      } catch (e) {
                        AppLogging.logError('Error deleting file from storage: $e');
                      }
                    }
                    Navigator.pop(context);
                  },
                ),
              ] else ...[
                ListTile(
                  leading: const Icon(Icons.person, color: Colors.grey),
                  title: const Text('Delete for me'),
                  subtitle: const Text('Only you won\'t see this message'),
                  onTap: () async {
                    final chatRoomId = _getChatRoomId(message.senderId, message.receiverId);
                    await context.read<ChatBloc>().deleteMessage(chatRoomId, message.messageId);
                    Navigator.pop(context);
                  },
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  void _deleteSelectedMessages() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Delete Messages'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: _selectedMessageIds.map((id) {
                final message = _messages.firstWhere((m) => m.messageId == id);
                String preview;
                switch (message.messageType) {
                  case MessageType.text:
                    preview = message.text;
                    break;
                  case MessageType.image:
                    preview = 'Image';
                    break;
                  case MessageType.video:
                    preview = 'Video';
                    break;
                  case MessageType.audio:
                    preview = 'Audio';
                    break;
                  case MessageType.file:
                  case MessageType.document:
                    preview = 'File';
                    break;
                  default:
                    preview = 'Message';
                }
                return ListTile(
                  title: Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
                  leading: Icon(_getMessageTypeIcon(message.messageType)),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final currentUserId = _firebaseAuth.currentUser!.uid;
      final chatRoomId = _getChatRoomId(currentUserId, widget.receiverId);
      for (final messageId in _selectedMessageIds) {
        final message = _messages.firstWhere((m) => m.messageId == messageId);
        if (message.senderId == currentUserId) {
          await context.read<ChatBloc>().deleteMessage(chatRoomId, messageId);
          if (message.fileUrl != null && message.fileUrl!.isNotEmpty && message.messageType != MessageType.text) {
            try {
              await FirebaseStorage.instance.refFromURL(message.fileUrl!).delete();
            } catch (e) {
              AppLogging.logError('Error deleting file: $e');
            }
          }
        }
      }
      setState(() {
        _selectedMessageIds.clear();
        _isMultiSelectMode = false;
      });
    }
  }

  IconData _getMessageTypeIcon(MessageType type) {
    switch (type) {
      case MessageType.text:
        return Icons.text_fields;
      case MessageType.image:
        return Icons.image;
      case MessageType.video:
        return Icons.videocam;
      case MessageType.audio:
        return Icons.audiotrack;
      case MessageType.file:
      case MessageType.document:
        return Icons.insert_drive_file;
      default:
        return Icons.message;
    }
  }

  void _copySelectedMessages() {
    final texts = _selectedMessageIds.map((id) => _messages.firstWhere((m) => m.messageId == id).text).where((t) => t.isNotEmpty).join('\n');
    if (texts.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: texts));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Messages copied to clipboard'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
    setState(() {
      _selectedMessageIds.clear();
      _isMultiSelectMode = false;
    });
  }

  void _starSelectedMessages() async {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final chatId = _getChatRoomId(currentUserId, widget.receiverId);
    for (final messageId in _selectedMessageIds) {
      await context.read<ChatBloc>().toggleStarMessage(chatId, messageId, true);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_selectedMessageIds.length} message(s) starred'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'View',
          onPressed: () {
            Navigator.pushNamed(context, Routes.starredMessagesScreen);
          },
        ),
      ),
    );

    setState(() {
      _selectedMessageIds.clear();
      _isMultiSelectMode = false;
    });
  }

  void _forwardSelectedMessages() async {
    final result = await Navigator.pushNamed(
      context,
      Routes.selectContactsScreen,
    );

    if (result != null && result is Map<String, dynamic>) {
      final receiverId = result['receiverId'] as String;
      final receiverName = result['receiverName'] as String;

      for (final messageId in _selectedMessageIds) {
        final message = _messages.firstWhere((m) => m.messageId == messageId);

        final forwardedMessage = message.copyWith(
          messageId: DateTime.now().millisecondsSinceEpoch.toString(),
          senderId: FirebaseAuth.instance.currentUser!.uid,
          receiverId: receiverId,
          timestamp: Timestamp.now(),
          isRead: false,
          isDelivered: false,
          isSent: false,
        );

        await context.read<ChatBloc>().sendMessage(
          forwardedMessage,
          {
            'lastMessage': forwardedMessage.text,
            'lastMessageTimestamp': forwardedMessage.timestamp,
            'participantIds': [forwardedMessage.senderId, receiverId],
            'otherParticipantName': receiverName,
          },
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Forwarded ${_selectedMessageIds.length} message(s) to $receiverName'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

      _exitMultiSelectMode();
    }
  }

  void _exitMultiSelectMode() {
    setState(() {
      _selectedMessageIds.clear();
      _isMultiSelectMode = false;
    });
  }

  void _openMediaGallery() {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final chatId = _getChatRoomId(currentUserId, widget.receiverId);

    Navigator.pushNamed(
      context,
      Routes.mediaGalleryScreen,
      arguments: {
        'chatId': chatId,
        'receiverName': widget.receiverName,
      },
    );
  }

  void _openDisappearingMessages() {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final chatId = _getChatRoomId(currentUserId, widget.receiverId);

    Navigator.pushNamed(
      context,
      Routes.disappearingMessagesScreen,
      arguments: {
        'chatId': chatId,
        'receiverName': widget.receiverName,
      },
    );
  }

  void _openScheduleMessage() {
    Navigator.pushNamed(
      context,
      Routes.scheduleMessageScreen,
      arguments: {
        'receiverId': widget.receiverId,
        'receiverName': widget.receiverName,
      },
    );
  }

  void _openBlockReport() {
    Navigator.pushNamed(
      context,
      Routes.blockReportScreen,
      arguments: {
        'userId': widget.receiverId,
        'userName': widget.receiverName,
      },
    );
  }

  Future<void> _pickAndSendMedia(MessageType type) async {
    File? pickedFile;
    String? caption;

    switch (type) {
      case MessageType.image:
        pickedFile = await context.read<ChatBloc>().pickImage();
        if (pickedFile != null && mounted) {
          await showDialog(
            context: context,
            builder: (dialogContext) {
              final captionController = TextEditingController();
              return AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: const Text('Add Caption'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(pickedFile!, height: 150, fit: BoxFit.cover),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: captionController,
                      decoration: InputDecoration(
                        hintText: 'Type a caption...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      caption = captionController.text.trim();
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Send'),
                  ),
                ],
              );
            },
          );
        }
        break;
      case MessageType.video:
        pickedFile = await context.read<ChatBloc>().pickVideo();
        break;
      case MessageType.audio:
        pickedFile = await context.read<ChatBloc>().pickAudio();
        break;
      case MessageType.document:
        pickedFile = await context.read<ChatBloc>().pickDocument();
        break;
      default:
        return;
    }

    if (pickedFile != null) {
      final currentUserId = _firebaseAuth.currentUser!.uid;
      final message = Message(
        senderId: currentUserId,
        receiverId: widget.receiverId,
        fileUrl: '',
        messageType: type,
        timestamp: Timestamp.now(),
        messageId: '',
        isDelivered: false,
        isRead: false,
        isSent: false,
        text: '',
        caption: caption,
      );
      context.read<ChatBloc>().sendMediaMessage(
        senderId: currentUserId,
        receiverId: widget.receiverId,
        file: pickedFile,
        messageType: type,
        caption: caption,
        args: {
          'lastMessage': type.name,
          'lastMessageTimestamp': message.timestamp,
          'participantIds': [currentUserId, widget.receiverId]
        },
      );
    }
  }
}
