import 'package:sqflite/sqflite.dart';
import '../db/db_helper.dart';
import '../models/conversation.dart';

class ConversationDao {
  static const String table = 'conversations';

  // إدخال محادثة جديدة
  static Future<int> insert(Conversation c) async {
    final db = await DBHelper.instance();
    return await db.insert(
      table,
      c.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // جلب المحادثات حسب المستخدم
  static Future<List<Conversation>> fetchByUser(int userId) async {
    final db = await DBHelper.instance();
    final rows = await db.query(
      table,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp ASC',
    );
    return rows.map((map) => Conversation.fromMap(map)).toList();
  }

  // حذف كل محادثات مستخدم معين
  static Future<int> deleteAllForUser(int userId) async {
    final db = await DBHelper.instance();
    return await db.delete(
      table,
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
}

