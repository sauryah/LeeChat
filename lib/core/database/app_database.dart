import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static const String databaseName = 'leechat.db';
  static const int databaseVersion = 1;

  Database? _db;
  final DatabaseFactory? customFactory;

  AppDatabase({this.customFactory});

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await initDatabase();
    return _db!;
  }

  Future<Database> initDatabase({String? inMemoryPath}) async {
    final dbFactory = customFactory ?? databaseFactory;
    final String path;
    if (inMemoryPath != null) {
      path = inMemoryPath;
    } else {
      final dbPath = await dbFactory.getDatabasesPath();
      path = join(dbPath, databaseName);
    }

    return dbFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE user_identities (
        peer_id TEXT PRIMARY KEY,
        display_name TEXT NOT NULL,
        public_key TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE contacts (
        peer_id TEXT PRIMARY KEY,
        display_name TEXT NOT NULL,
        public_key TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_contacts_display_name ON contacts(display_name);
    ''');

    await db.execute('''
      CREATE TABLE conversations (
        id TEXT PRIMARY KEY,
        peer_id TEXT NOT NULL UNIQUE,
        last_message_id TEXT,
        last_message_body TEXT,
        last_message_timestamp INTEGER NOT NULL,
        unread_count INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE messages (
        id TEXT PRIMARY KEY,
        conversation_id TEXT NOT NULL,
        sender_peer_id TEXT NOT NULL,
        recipient_peer_id TEXT NOT NULL,
        body TEXT NOT NULL,
        timestamp INTEGER NOT NULL,
        delivery_state TEXT NOT NULL,
        direction TEXT NOT NULL,
        FOREIGN KEY (conversation_id) REFERENCES conversations(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_messages_conversation_id ON messages(conversation_id);
    ''');

    await db.execute('''
      CREATE INDEX idx_messages_timestamp ON messages(timestamp);
    ''');

    await db.execute('''
      CREATE INDEX idx_messages_conv_timestamp ON messages(conversation_id, timestamp ASC);
    ''');

    await db.execute('''
      CREATE TABLE peer_sessions (
        id TEXT PRIMARY KEY,
        peer_id TEXT NOT NULL,
        connection_type TEXT NOT NULL,
        connected_at INTEGER NOT NULL,
        disconnected_at INTEGER,
        ice_transport_state TEXT
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Migrations for future database versions
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
