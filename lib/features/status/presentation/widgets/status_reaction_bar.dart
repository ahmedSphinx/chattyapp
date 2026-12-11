import 'package:flutter/material.dart';

class StatusReactionBar extends StatelessWidget {
  final Function(String) onReactionSelected;
  final VoidCallback onClose;

  const StatusReactionBar({
    Key? key,
    required this.onReactionSelected,
    required this.onClose,
  }) : super(key: key);

  static const List<String> _reactions = ['❤️', '😂', '😮', '😢', '😡', '👍', '👎', '🔥'];

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClose,
      child: Container(
        color: Colors.black.withOpacity(0.5),
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: _reactions.map((emoji) {
                return GestureDetector(
                  onTap: () => onReactionSelected(emoji),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
