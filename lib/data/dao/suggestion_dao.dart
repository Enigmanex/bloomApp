import 'package:sqflite/sqflite.dart';
import '../db/db_helper.dart';
import '../models/suggestion.dart';

class SuggestionDao {
  static const String table = 'suggestion_library'; // ✅ الجدول الجديد

  // جلب اقتراح عشوائي حسب المزاج
  static Future<Suggestion?> getRandomByMood(String mood) async {
    final db = await DBHelper.instance();
    final rows = await db.query(
      table,
      where: 'target_mood = ?',
      whereArgs: [mood],
    );

    final suggestions = rows.map(Suggestion.fromMap).toList();
    if (suggestions.isEmpty) return null;

    suggestions.shuffle();
    return suggestions.first;
  }

  // جلب كل الاقتراحات (للتأكد من البيانات)
  static Future<List<Suggestion>> fetchAll() async {
    final db = await DBHelper.instance();
    final rows = await db.query(table);
    return rows.map(Suggestion.fromMap).toList();
  }

  // جلب اقتراحات حسب الفئة
  static Future<List<Suggestion>> fetchByCategory(String category) async {
    final db = await DBHelper.instance();
    final rows = await db.query(
      table,
      where: 'category = ?',
      whereArgs: [category],
    );
    return rows.map(Suggestion.fromMap).toList();
  }

  // إضافة اقتراح جديد للمخزون
  static Future<int> insert(Suggestion s) async {
    final db = await DBHelper.instance();
    return await db.insert(
      table,
      s.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

