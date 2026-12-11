import 'package:chattyapp/core/database/local_database_service.dart';
import 'package:chattyapp/features/chat/domain/entities/conversation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sqflite/sqflite.dart';

abstract class ConversationLocalDataSource {
  Future<List<Conversation>> getConversations();
  Future<void> saveConversations(List<Conversation> conversations);
}

class ConversationLocalDataSourceImpl implements ConversationLocalDataSource {
  final LocalDatabaseService _databaseService;

  ConversationLocalDataSourceImpl(this._databaseService);

  @override
  Future<List<Conversation>> getConversations() async {
    final db = await _databaseService.database;
    final List<Map<String, dynamic>> maps = await db.query('conversations', orderBy: 'lastMessageTimestamp DESC');

    return List.generate(maps.length, (i) => _fromDbMap(maps[i]));
  }

  @override
  Future<void> saveConversations(List<Conversation> conversations) async {
    final db = await _databaseService.database;
    final batch = db.batch();

    for (final conversation in conversations) {
      batch.insert(
        'conversations',
        _toDbMap(conversation),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Map<String, dynamic> _toDbMap(Conversation conversation) {
    return {
      'id': conversation.conversationId,
      'participantIds': conversation.participantIds.join(','), // Store as comma-separated string
      'receiverName': conversation.otherParticipantName,
      'receiverProfilePic': conversation.otherParticipantProfilePic,
      'lastMessage': conversation.lastMessage,
      'lastMessageTimestamp': conversation.lastMessageTimestamp.millisecondsSinceEpoch,
    };
  }

  Conversation _fromDbMap(Map<String, dynamic> map) {
    return Conversation(
      conversationId: map['id'] as String? ?? '',
      participantIds: (map['participantIds'] as String? ?? '').split(',').where((id) => id.isNotEmpty).toList(),
      otherParticipantName: map['receiverName'] as String? ?? 'Unknown User',
      otherParticipantProfilePic: map['receiverProfilePic'] as String? ?? '',
      lastMessage: map['lastMessage'] as String? ?? 'No messages yet',
      lastMessageTimestamp: Timestamp.fromMillisecondsSinceEpoch(map['lastMessageTimestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch),
    );
  }
}
