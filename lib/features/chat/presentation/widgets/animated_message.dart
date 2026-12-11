import 'package:flutter/material.dart';

class AnimatedMessage extends StatefulWidget {
  final Widget child;
  final int index;
  final Function(Offset) onSwipe;
  final VoidCallback onSwipeEnd;

  const AnimatedMessage({super.key, 
    required this.child,
    required this.index,
    required this.onSwipe,
    required this.onSwipeEnd,
  });

  @override
  State<AnimatedMessage> createState() => _AnimatedMessageState();
}

class _AnimatedMessageState extends State<AnimatedMessage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    final delay = (widget.index * 100).clamp(0, 500);

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(
          delay / 500,
          1.0,
          curve: Curves.easeOut,
        ),
      ),
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(
          delay / 500,
          1.0,
          curve: Curves.easeOut,
        ),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: GestureDetector(
          onHorizontalDragUpdate: (details) {
            widget.onSwipe(details.delta);
          },
          onHorizontalDragEnd: (details) {
            widget.onSwipeEnd();
          },
          child: widget.child,
        ),
      ),
    );
  }
}