import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../core/constants/app_constants.dart';

class DatabaseHelper {
  static DatabaseHelper? _instance;
  static Database? _database;

  DatabaseHelper._();

  static DatabaseHelper get instance {
    _instance ??= DatabaseHelper._();
    return _instance!;
  }

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    return await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Devices table
    await db.execute('''
      CREATE TABLE devices (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        platform INTEGER NOT NULL DEFAULT 2,
        ip_address TEXT,
        port INTEGER,
        discovered_at TEXT NOT NULL,
        is_trusted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Chats table
    await db.execute('''
      CREATE TABLE chats (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type INTEGER NOT NULL DEFAULT 0,
        member_ids TEXT NOT NULL,
        unread_count INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT,
        avatar_url TEXT,
        is_encrypted INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Messages table
    await db.execute('''
      CREATE TABLE messages (
        id TEXT PRIMARY KEY,
        chat_id TEXT NOT NULL,
        sender_id TEXT NOT NULL,
        sender_name TEXT,
        content TEXT NOT NULL,
        type INTEGER NOT NULL DEFAULT 0,
        status INTEGER NOT NULL DEFAULT 0,
        timestamp TEXT NOT NULL,
        file_id TEXT,
        reply_to_id TEXT,
        FOREIGN KEY (chat_id) REFERENCES chats(id) ON DELETE CASCADE
      )
    ''');

    // File transfers table
    await db.execute('''
      CREATE TABLE file_transfers (
        id TEXT PRIMARY KEY,
        file_name TEXT NOT NULL,
        file_path TEXT NOT NULL,
        file_size INTEGER NOT NULL,
        category INTEGER NOT NULL DEFAULT 5,
        direction INTEGER NOT NULL,
        state INTEGER NOT NULL DEFAULT 0,
        peer_id TEXT NOT NULL,
        peer_name TEXT,
        bytes_transferred INTEGER NOT NULL DEFAULT 0,
        speed REAL NOT NULL DEFAULT 0,
        started_at TEXT NOT NULL,
        completed_at TEXT,
        chat_id TEXT,
        error_message TEXT,
        checksum TEXT
      )
    ''');

    // Encryption keys table
    await db.execute('''
      CREATE TABLE encryption_keys (
        peer_id TEXT PRIMARY KEY,
        public_key TEXT NOT NULL,
        session_key TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT
      )
    ''');

    // Create indices for performance
    await db.execute(
        'CREATE INDEX idx_messages_chat_id ON messages(chat_id)');
    await db.execute(
        'CREATE INDEX idx_messages_timestamp ON messages(timestamp)');
    await db.execute(
        'CREATE INDEX idx_file_transfers_peer ON file_transfers(peer_id)');
    await db.execute(
        'CREATE INDEX idx_file_transfers_state ON file_transfers(state)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle future migrations
  }

  Future<void> close() async {
    final db = await database;
    db.close();
    _database = null;
  }
}
