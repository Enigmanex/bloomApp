import 'package:sqflite/sqflite.dart';
import 'package:bcrypt/bcrypt.dart';
import '../db/db_helper.dart';
import '../models/user.dart';

class UserDao {
  static const String table = 'users';

  static Future<int> insert(User user) async {
    final db = await DBHelper.instance();
    final hashedPassword = BCrypt.hashpw(user.password, BCrypt.gensalt());
    return await db.insert(
      table,
      {
        'nickname': user.nickname,
        'password': hashedPassword,
        'gender': user.gender,
        'age': user.age,
        'character': user.character,
        'isNew': user.isNew ?? 1,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<User>> fetchAll() async {
    final db = await DBHelper.instance();
    final rows = await db.query(table, orderBy: 'id DESC');
    return rows.map((e) => User.fromMap(e)).toList();
  }

  static Future<User?> fetchByNickname(String nickname) async {
    final db = await DBHelper.instance();
    final rows = await db.query(
      table,
      where: 'nickname = ?',
      whereArgs: [nickname],
      limit: 1,
    );
    if (rows.isNotEmpty) return User.fromMap(rows.first);
    return null;
  }

  static Future<bool> checkPassword(String nickname, String password) async {
    final user = await fetchByNickname(nickname);
    if (user == null) return false;
    return BCrypt.checkpw(password, user.password);
  }

  static Future<int> delete(int id) async {
    final db = await DBHelper.instance();
    return await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  static Future<int> update(User user) async {
    final db = await DBHelper.instance();
    final hashedPassword = BCrypt.hashpw(user.password, BCrypt.gensalt());
    return await db.update(
      table,
      {
        'nickname': user.nickname,
        'password': hashedPassword,
        'gender': user.gender,
        'age': user.age,
        'character': user.character,
        'isNew': user.isNew ?? 0,
      },
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }
}

