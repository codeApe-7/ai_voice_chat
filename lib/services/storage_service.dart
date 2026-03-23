import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/chat_message.dart';

/// 本地存储服务
/// 使用 SQLite 持久化对话历史
class StorageService {
  static const String _dbName = 'ai_voice_chat.db';
  static const String _tableName = 'messages';
  static const int _dbVersion = 1;

  Database? _database;

  /// 获取数据库实例
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// 初始化数据库
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        // 创建消息表
        await db.execute('''
          CREATE TABLE $_tableName (
            id TEXT PRIMARY KEY,
            content TEXT NOT NULL,
            sender TEXT NOT NULL,
            emotion TEXT,
            timestamp INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  /// 保存消息到数据库
  Future<void> saveMessage(ChatMessage message) async {
    final db = await database;
    await db.insert(
      _tableName,
      message.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// 批量保存消息
  Future<void> saveMessages(List<ChatMessage> messages) async {
    final db = await database;
    final batch = db.batch();
    for (final message in messages) {
      batch.insert(
        _tableName,
        message.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// 加载所有对话历史
  /// 按时间戳升序排列
  Future<List<ChatMessage>> loadMessages() async {
    final db = await database;
    final maps = await db.query(
      _tableName,
      orderBy: 'timestamp ASC',
    );
    return maps.map((map) => ChatMessage.fromMap(map)).toList();
  }

  /// 清空所有对话历史
  Future<void> clearMessages() async {
    final db = await database;
    await db.delete(_tableName);
  }

  /// 获取消息总数
  Future<int> getMessageCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM $_tableName');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// 释放资源
  Future<void> dispose() async {
    await _database?.close();
    _database = null;
  }
}
