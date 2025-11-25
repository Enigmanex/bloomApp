import 'package:sqflite/sqflite.dart';
import '../db/db_helper.dart';
import '../models/mood_entry.dart';

class MoodEntryDao {
  static const String table = 'mood_entries';

  // إدخال mood جديد
  static Future<int> insert(MoodEntry e) async {
    final db = await DBHelper.instance();
    return await db.insert(
      table,
      e.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // جلب كل mood entries لليوزر
  static Future<List<MoodEntry>> fetchAll({required int userId}) async {
    final db = await DBHelper.instance();
    final rows = await db.query(
      table,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date ASC',
    );
    return rows.map(MoodEntry.fromMap).toList();
  }

  // جلب mood entries لليوم
  static Future<List<MoodEntry>> fetchByUserAndDate(int userId, String date) async {
    final db = await DBHelper.instance();
    final rows = await db.query(
      table,
      where: 'user_id = ? AND date = ?',
      whereArgs: [userId, date],
      limit: 1,
    );
    if (rows.isEmpty) return [];
    return rows.map(MoodEntry.fromMap).toList();
  }
}
