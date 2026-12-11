import 'dart:io';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LocalDatabaseService {
  static final LocalDatabaseService instance = LocalDatabaseService._init();
  static Database? _database;

  LocalDatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('chatty.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    // Increment version to 5 for Status feature support
    return await openDatabase(path, version: 5, onCreate: _createDB, onUpgrade: _onUpgrade);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const intType = 'INTEGER NOT NULL';
    const nullableTextType = 'TEXT';
    const nullableIntType = 'INTEGER';
    const realType = 'REAL';

    // Enhanced messages table with all fields for offline-first support
    await db.execute('''
CREATE TABLE messages (
  id $idType,
  clientMessageId $textType,
  chatId $textType,
  senderId $textType,
  receiverId $textType,
  content TEXT DEFAULT '',
  caption $nullableTextType,
  timestamp $intType,
  clientTimestamp $nullableIntType,
  status $textType,
  messageType $textType,
  mediaUrl $nullableTextType,
  localPath $nullableTextType,
  isRead INTEGER DEFAULT 0,
  isDelivered INTEGER DEFAULT 0,
  isSent INTEGER DEFAULT 0,
  deliveredAt $nullableIntType,
  readAt $nullableIntType,
  editedAt $nullableIntType,
  deletedAt $nullableIntType,
  deletedForEveryone INTEGER DEFAULT 0,
  isStarred INTEGER DEFAULT 0,
  retryCount INTEGER DEFAULT 0,
  lastRetryAt $nullableIntType,
  uploadProgress $realType,
  uploadSessionId $nullableTextType,
  repliedToMessageId $nullableTextType,
  repliedTo $nullableTextType,
  repliedToSenderId $nullableTextType
  )
''');

    // Create indices for performance
    await db.execute('CREATE INDEX idx_messages_chat_timestamp ON messages(chatId, timestamp)');
    await db.execute('CREATE INDEX idx_messages_status ON messages(status)');
    await db.execute('CREATE INDEX idx_messages_client_id ON messages(clientMessageId)');
    await db.execute('CREATE INDEX idx_messages_starred ON messages(isStarred) WHERE isStarred = 1');

    await db.execute('''
CREATE TABLE conversations (
  id $idType,
  participantIds $textType,
  receiverName $textType,
  receiverProfilePic $nullableTextType,
  lastMessage $textType,
  lastMessageTimestamp $intType,
  unreadCount INTEGER DEFAULT 0
  )
''');

    // Offline queue table for pending operations
    await db.execute('''
CREATE TABLE offline_queue (
  id $idType,
  operationType $textType,
  messageId $textType,
  chatId $textType,
  payload $textType,
  createdAt $intType,
  retryCount INTEGER DEFAULT 0,
  lastRetryAt $nullableIntType,
  priority INTEGER DEFAULT 0
  )
''');

    await db.execute('CREATE INDEX idx_offline_queue_priority ON offline_queue(priority DESC, createdAt ASC)');

    // Status feature tables
    await _createStatusTables(db);
  }

  Future<void> _createStatusTables(Database db) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const intType = 'INTEGER NOT NULL';
    const nullableTextType = 'TEXT';
    const nullableIntType = 'INTEGER';
    const realType = 'REAL';

    // Status collections table
    await db.execute('''
CREATE TABLE status_collections (
  userId $idType,
  userName $textType,
  userProfilePic $nullableTextType,
  lastUpdated $intType,
  totalItems INTEGER DEFAULT 0,
  unseenCount INTEGER DEFAULT 0,
  privacySettings $nullableTextType,
  lastSyncedAt $nullableIntType,
  isOwn INTEGER DEFAULT 0
)
''');

    // Status items table
    await db.execute('''
CREATE TABLE status_items (
  id $idType,
  userId $textType,
  type $textType,
  content $nullableTextType,
  mediaUrl $nullableTextType,
  localPath $nullableTextType,
  thumbnailUrl $nullableTextType,
  localThumbnailPath $nullableTextType,
  caption $nullableTextType,
  duration $nullableIntType,
  createdAt $intType,
  expiresAt $intType,
  viewCount INTEGER DEFAULT 0,
  reactionCount INTEGER DEFAULT 0,
  replyCount INTEGER DEFAULT 0,
  isViewed INTEGER DEFAULT 0,
  isMine INTEGER DEFAULT 0,
  uploadStatus TEXT DEFAULT 'pending',
  uploadProgress $realType DEFAULT 0.0,
  uploadSessionId $nullableTextType,
  retryCount INTEGER DEFAULT 0,
  lastRetryAt $nullableIntType,
  FOREIGN KEY (userId) REFERENCES status_collections(userId)
)
''');

    // Status viewers table (privacy-aware)
    await db.execute('''
CREATE TABLE status_viewers (
  statusItemId $textType,
  viewerId $textType,
  viewedAt $intType,
  deviceId $nullableTextType,
  PRIMARY KEY (statusItemId, viewerId),
  FOREIGN KEY (statusItemId) REFERENCES status_items(id)
)
''');

    // Status reactions table
    await db.execute('''
CREATE TABLE status_reactions (
  statusItemId $textType,
  userId $textType,
  emoji $textType,
  reactedAt $intType,
  PRIMARY KEY (statusItemId, userId),
  FOREIGN KEY (statusItemId) REFERENCES status_items(id)
)
''');

    // Status replies table (links to messages)
    await db.execute('''
CREATE TABLE status_replies (
  id $idType,
  statusItemId $textType,
  statusOwnerId $textType,
  senderId $textType,
  messageId $textType,
  chatId $textType,
  repliedAt $intType,
  content $nullableTextType,
  FOREIGN KEY (statusItemId) REFERENCES status_items(id),
  FOREIGN KEY (messageId) REFERENCES messages(id)
)
''');

    // Indices for performance
    await db.execute('CREATE INDEX idx_status_items_user_created ON status_items(userId, createdAt DESC)');
    await db.execute('CREATE INDEX idx_status_items_expires ON status_items(expiresAt)');
    await db.execute('CREATE INDEX idx_status_items_upload_status ON status_items(uploadStatus)');
    await db.execute('CREATE INDEX idx_status_viewers_status ON status_viewers(statusItemId)');
    await db.execute('CREATE INDEX idx_status_reactions_status ON status_reactions(statusItemId)');
    await db.execute('CREATE INDEX idx_status_collections_own ON status_collections(isOwn)');
  }

  // Add the onUpgrade callback
  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('DROP TABLE IF EXISTS messages');
      await _createDB(db, newVersion);
      return; // Full recreation, no need to continue
    }
    if (oldVersion < 3) {
      await db.execute('''
CREATE TABLE IF NOT EXISTS conversations (
  id TEXT PRIMARY KEY,
  participantIds TEXT NOT NULL,
  receiverName TEXT NOT NULL,
  receiverProfilePic TEXT,
  lastMessage TEXT NOT NULL,
  lastMessageTimestamp INTEGER NOT NULL
  )
''');
    }
    if (oldVersion < 4) {
      // Add new columns to messages table
      await db.execute('ALTER TABLE messages ADD COLUMN clientMessageId TEXT');
      await db.execute('ALTER TABLE messages ADD COLUMN caption TEXT');
      await db.execute('ALTER TABLE messages ADD COLUMN clientTimestamp INTEGER');
      await db.execute('ALTER TABLE messages ADD COLUMN isRead INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE messages ADD COLUMN isDelivered INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE messages ADD COLUMN isSent INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE messages ADD COLUMN deliveredAt INTEGER');
      await db.execute('ALTER TABLE messages ADD COLUMN readAt INTEGER');
      await db.execute('ALTER TABLE messages ADD COLUMN editedAt INTEGER');
      await db.execute('ALTER TABLE messages ADD COLUMN deletedAt INTEGER');
      await db.execute('ALTER TABLE messages ADD COLUMN deletedForEveryone INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE messages ADD COLUMN isStarred INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE messages ADD COLUMN retryCount INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE messages ADD COLUMN lastRetryAt INTEGER');
      await db.execute('ALTER TABLE messages ADD COLUMN uploadProgress REAL');
      await db.execute('ALTER TABLE messages ADD COLUMN uploadSessionId TEXT');
      await db.execute('ALTER TABLE messages ADD COLUMN repliedToMessageId TEXT');
      await db.execute('ALTER TABLE messages ADD COLUMN repliedTo TEXT');
      await db.execute('ALTER TABLE messages ADD COLUMN repliedToSenderId TEXT');

      // Add indices
      await db.execute('CREATE INDEX IF NOT EXISTS idx_messages_chat_timestamp ON messages(chatId, timestamp)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_messages_status ON messages(status)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_messages_client_id ON messages(clientMessageId)');

      // Add unreadCount to conversations
      await db.execute('ALTER TABLE conversations ADD COLUMN unreadCount INTEGER DEFAULT 0');

      // Create offline queue table
      await db.execute('''
CREATE TABLE IF NOT EXISTS offline_queue (
  id TEXT PRIMARY KEY,
  operationType TEXT NOT NULL,
  messageId TEXT NOT NULL,
  chatId TEXT NOT NULL,
  payload TEXT NOT NULL,
  createdAt INTEGER NOT NULL,
  retryCount INTEGER DEFAULT 0,
  lastRetryAt INTEGER,
  priority INTEGER DEFAULT 0
  )
''');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_offline_queue_priority ON offline_queue(priority DESC, createdAt ASC)');

      // Backfill clientMessageId for existing messages
      await db.execute('UPDATE messages SET clientMessageId = id WHERE clientMessageId IS NULL');
    }
    if (oldVersion < 5) {
      // Add Status feature tables
      await _createStatusTables(db);
    }
  }

  /// Clean up old cached messages (TTL: 30 days)
  Future<int> cleanupOldMessages({int ttlDays = 30}) async {
    final db = await database;
    final cutoffTimestamp = DateTime.now().subtract(Duration(days: ttlDays)).millisecondsSinceEpoch;
    return await db.delete(
      'messages',
      where: 'timestamp < ? AND isStarred = 0',
      whereArgs: [cutoffTimestamp],
    );
  }

  /// Get database size in bytes
  Future<int> getDatabaseSize() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'chatty.db');
    final file = File(path);
    if (await file.exists()) {
      return await file.length();
    }
    return 0;
  }
}
