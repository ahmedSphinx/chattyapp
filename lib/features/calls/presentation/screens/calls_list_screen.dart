import 'package:flutter/material.dart';

enum CallType { audio, video }

class CallsScreen extends StatelessWidget {
  final String receiverId;
  final String receiverName;
  final CallType callType;

  const CallsScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
    required this.callType,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          callType == CallType.audio ? 'Audio Call' : 'Video Call',
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Calling $receiverName...'),
            Text('Call Type: ${callType.name}'),
            // Add call UI elements here
          ],
        ),
      ),
    );
  }
}
