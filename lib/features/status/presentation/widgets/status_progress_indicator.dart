import 'package:flutter/material.dart';

class StatusProgressIndicator extends StatelessWidget {
  final int itemCount;
  final int currentIndex;
  final double progress;

  const StatusProgressIndicator({
    Key? key,
    required this.itemCount,
    required this.currentIndex,
    required this.progress,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(itemCount, (index) {
        return Expanded(
          child: Container(
            height: 2,
            margin: EdgeInsets.symmetric(horizontal: 1),
            child: LinearProgressIndicator(
              value: _getProgressForIndex(index),
              backgroundColor: Colors.white.withOpacity(0.3),
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        );
      }),
    );
  }

  double _getProgressForIndex(int index) {
    if (index < currentIndex) {
      return 1.0; // Completed
    } else if (index == currentIndex) {
      return progress; // Current progress
    } else {
      return 0.0; // Not started
    }
  }
}
