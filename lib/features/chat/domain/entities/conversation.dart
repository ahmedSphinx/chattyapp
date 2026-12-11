import 'package:cloud_firestore/cloud_firestore.dart';

class Conversation {
  final String conversationId;
  final List<String> participantIds;
  final String lastMessage;
  final Timestamp lastMessageTimestamp;
  final String otherParticipantName; // To display in the list
  final String otherParticipantProfilePic; // To display in the list

  Conversation({
    required this.conversationId,
    required this.participantIds,
    required this.lastMessage,
    required this.lastMessageTimestamp,
    required this.otherParticipantName,
    required this.otherParticipantProfilePic,
  });

  factory Conversation.fromMap(Map<String, dynamic> map) {
    return Conversation(
      conversationId: map['conversationId'] as String? ?? '',
      participantIds: List<String>.from(map['participantIds'] as List? ?? []),
      lastMessage: map['lastMessage'] as String? ?? 'No messages yet',
      lastMessageTimestamp: map['lastMessageTimestamp'] as Timestamp? ?? Timestamp.now(),
      otherParticipantName: map['otherParticipantName'] as String? ?? 'Unknown User',
      otherParticipantProfilePic: map['otherParticipantProfilePic'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'conversationId': conversationId,
      'participantIds': participantIds,
      'lastMessage': lastMessage,
      'lastMessageTimestamp': lastMessageTimestamp,
      'otherParticipantName': otherParticipantName,
      'otherParticipantProfilePic': otherParticipantProfilePic,
    };
  }

  Conversation copyWith({
    String? conversationId,
    List<String>? participantIds,
    String? lastMessage,
    Timestamp? lastMessageTimestamp,
    String? otherParticipantName,
    String? otherParticipantProfilePic,
  }) {
    return Conversation(
      conversationId: conversationId ?? this.conversationId,
      participantIds: participantIds ?? this.participantIds,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTimestamp: lastMessageTimestamp ?? this.lastMessageTimestamp,
      otherParticipantName: otherParticipantName ?? this.otherParticipantName,
      otherParticipantProfilePic: otherParticipantProfilePic ?? this.otherParticipantProfilePic,
    );
  }
}
