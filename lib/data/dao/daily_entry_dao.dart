import 'package:sqflite/sqflite.dart';
import '../db/db_helper.dart';
import '../models/daily_entry.dart';

class DailyEntryDao {
  static const String table = 'daily_entries';

  // upsert: لو فيه نفس (user_id, date) يستبدله
  static Future<int> upsert(DailyEntry e) async {
    final db = await DBHelper.instance();
    return await db.insert(
      table,
      e.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // جلب سجل اليوم لمستخدم محدد
  static Future<DailyEntry?> fetchByUserAndDate(int userId, String date) async {
    final db = await DBHelper.instance();
    final rows = await db.query(
      table,
      where: 'user_id = ? AND date = ?',
      whereArgs: [userId, date],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DailyEntry.fromMap(rows.first);
  }

  // جلب مدى زمني
  static Future<List<DailyEntry>> fetchRange(
      int userId, String startDate, String endDate) async {
    final db = await DBHelper.instance();
    final rows = await db.query(
      table,
      where: 'user_id = ? AND date BETWEEN ? AND ?',
      whereArgs: [userId, startDate, endDate],
      orderBy: 'date DESC',
    );
    return rows.map(DailyEntry.fromMap).toList();
  }

  // آخر إدخال للمستخدم
  static Future<DailyEntry?> fetchLatest(int userId) async {
    final db = await DBHelper.instance();
    final rows = await db.query(
      table,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DailyEntry.fromMap(rows.first);
  }
}
