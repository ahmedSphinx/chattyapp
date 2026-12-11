import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:chattyapp/features/status/domain/entities/status_collection.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_bloc.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_event.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_state.dart';
import 'package:chattyapp/features/status/presentation/widgets/status_content_viewer.dart';
import 'package:chattyapp/features/status/presentation/widgets/status_progress_indicator.dart';
import 'package:chattyapp/features/status/presentation/widgets/status_reaction_bar.dart';

class StatusViewerScreen extends StatefulWidget {
  final StatusCollection collection;
  final int initialIndex;

  const StatusViewerScreen({
    Key? key,
    required this.collection,
    this.initialIndex = 0,
  }) : super(key: key);

  @override
  State<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends State<StatusViewerScreen> with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _progressController;
  late AnimationController _reactionController;

  int _currentIndex = 0;
  bool _isPaused = false;
  bool _showReactions = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    _progressController = AnimationController(
      duration: const Duration(seconds: 5), // 5 seconds per status
      vsync: this,
    );
    _reactionController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _startStatusTimer();
    _markCurrentStatusViewed();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _progressController.dispose();
    _reactionController.dispose();
    super.dispose();
  }

  void _startStatusTimer() {
    _progressController.reset();
    _progressController.forward().then((_) {
      if (!_isPaused && mounted) {
        _nextStatus();
      }
    });
  }

  void _pauseTimer() {
    setState(() {
      _isPaused = true;
    });
    _progressController.stop();
  }

  void _resumeTimer() {
    setState(() {
      _isPaused = false;
    });
    _progressController.forward();
  }

  void _nextStatus() {
    if (_currentIndex < widget.collection.items.length - 1) {
      setState(() {
        _currentIndex++;
      });
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      _startStatusTimer();
      _markCurrentStatusViewed();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _previousStatus() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      _startStatusTimer();
      _markCurrentStatusViewed();
    }
  }

  void _markCurrentStatusViewed() {
    final currentStatus = widget.collection.items[_currentIndex];
    if (!currentStatus.isViewed) {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
      context.read<StatusBloc>().add(
            ViewStatusRequested(
              statusId: currentStatus.id,
              viewerId: currentUserId,
            ),
          );
    }
  }

  void _toggleReactions() {
    setState(() {
      _showReactions = !_showReactions;
    });

    if (_showReactions) {
      _pauseTimer();
      _reactionController.forward();
    } else {
      _resumeTimer();
      _reactionController.reverse();
    }
  }

  void _onReactionSelected(String emoji) {
    final currentStatus = widget.collection.items[_currentIndex];
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    context.read<StatusBloc>().add(
          ReactToStatusRequested(
            statusId: currentStatus.id,
            userId: currentUserId,
            emoji: emoji,
          ),
        );
    _toggleReactions();
  }

  void _onReplyPressed() {
    final currentStatus = widget.collection.items[_currentIndex];
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    context.read<StatusBloc>().add(
          ReplyToStatusRequested(
            statusId: currentStatus.id,
            statusOwnerId: currentStatus.userId,
            senderId: currentUserId,
            replyText: '', // Would open reply dialog
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: BlocListener<StatusBloc, StatusState>(
        listener: (context, state) {
          if (state is StatusReactionAdded) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Reaction sent!'),
                duration: Duration(seconds: 1),
              ),
            );
          }
        },
        child: Stack(
          children: [
            // Status content
            PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                });
                _startStatusTimer();
                _markCurrentStatusViewed();
              },
              itemCount: widget.collection.items.length,
              itemBuilder: (context, index) {
                final status = widget.collection.items[index];
                return StatusContentViewer(
                  status: status,
                  onTap: () {
                    if (_isPaused) {
                      _resumeTimer();
                    } else {
                      _pauseTimer();
                    }
                  },
                  onLongPress: _toggleReactions,
                );
              },
            ),

            // Top overlay with progress and user info
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 8,
                  left: 16,
                  right: 16,
                  bottom: 16,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.7),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    // Progress indicators
                    StatusProgressIndicator(
                      itemCount: widget.collection.items.length,
                      currentIndex: _currentIndex,
                      progress: _progressController.value,
                    ),

                    const SizedBox(height: 16),

                    // User info
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundImage: widget.collection.userProfilePic != null ? NetworkImage(widget.collection.userProfilePic!) : null,
                          child: widget.collection.userProfilePic == null ? Icon(Icons.person, color: Colors.white) : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.collection.userName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                _formatTimeAgo(widget.collection.items[_currentIndex].createdAt),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bottom overlay with reactions and reply
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  bottom: MediaQuery.of(context).padding.bottom + 16,
                  top: 16,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.7),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    // Reaction button
                    IconButton(
                      onPressed: _toggleReactions,
                      icon: const Icon(Icons.favorite_border, color: Colors.white),
                    ),

                    const SizedBox(width: 8),

                    // Reply button
                    Expanded(
                      child: GestureDetector(
                        onTap: _onReplyPressed,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white54),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Text(
                            'Reply...',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Reaction overlay
            if (_showReactions)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _reactionController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _reactionController.value,
                      child: StatusReactionBar(
                        onReactionSelected: _onReactionSelected,
                        onClose: _toggleReactions,
                      ),
                    );
                  },
                ),
              ),

            // Touch areas for navigation
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: MediaQuery.of(context).size.width * 0.3,
              child: GestureDetector(
                onTap: _previousStatus,
                child: Container(color: Colors.transparent),
              ),
            ),

            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: MediaQuery.of(context).size.width * 0.3,
              child: GestureDetector(
                onTap: _nextStatus,
                child: Container(color: Colors.transparent),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}
