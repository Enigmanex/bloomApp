import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static const _dbName = 'bloom.db';
  static const _dbVersion = 7;
  static Database? _db;

  static Future<Database> instance() async {
    if (_db != null) return _db!;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    _db = await openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nickname TEXT NOT NULL,
        password TEXT NOT NULL,
        gender TEXT CHECK (gender IN ('Male','Female')),
        age INTEGER,
        character TEXT,
        isNew INTEGER DEFAULT 1,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE mood_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        mood TEXT NOT NULL,
        note TEXT,
        date TEXT NOT NULL,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE conversations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        message TEXT NOT NULL,
        sender TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE suggestion_library (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        text TEXT NOT NULL,
        target_mood TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        mood_summary TEXT,
        notes_summary TEXT,
        created_at TEXT,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        UNIQUE(user_id, date)
      )
    ''');

    await _populateSuggestionLibrary(db);
  }

  static Future<void> _populateSuggestionLibrary(Database db) async {
    final List<Map<String, dynamic>> defaultSuggestions = [
      // اقتراحات للحزن - نفس أسماء المود عندك
      {
        'category': 'sad',
        'text': "💙 جرب تمشية في الحديقة واستنشاق الهواء النقي",
        'target_mood': 'Sad'
      },
      {
        'category': 'sad',
        'text': "📝 اكتب مشاعرك في مفكرة، هذا يساعد في التفريغ النفسي",
        'target_mood': 'Sad'
      },
      {
        'category': 'sad',
        'text': "☎️ اتصل بصديق مقرب وتحدث معه عن ما تشعر",
        'target_mood': 'Sad'
      },

      // اقتراحات للتوتر
      {
        'category': 'stressed',
        'text': "🌬️ خذ 5 دقائق لتمارين التنفس العميق: شهيق 4 ثوان، زفير 6 ثوان",
        'target_mood': 'Stressed'
      },
      {
        'category': 'stressed',
        'text': "🧘‍♂️ جرب تمارين الاسترخاء العضلي: شد وارتخاء العضلات",
        'target_mood': 'Stressed'
      },

      // اقتراحات للسعادة
      {
        'category': 'happy',
        'text': "🎉 شارك سعادتك مع الآخرين، الفرح يتضاعف عندما نشاركه",
        'target_mood': 'Happy'
      },
      {
        'category': 'happy',
        'text': "🚀 استغل طاقتك الإيجابية في بدء مشروع جديد",
        'target_mood': 'Happy'
      },

      // اقتراحات للحماس
      {
        'category': 'excited',
        'text': "🎯 ضع أهدافاً جديدة واستغل هذه الطاقة الإيجابية",
        'target_mood': 'Excited'
      },
      {
        'category': 'excited',
        'text': "💫 خطط لشيء مميز تستطيع تحقيقه في هذه الفترة",
        'target_mood': 'Excited'
      },

      // اقتراحات محايدة
      {
        'category': 'general',
        'text': "✨ خصص 10 دقائق يومياً لهواية تحبها",
        'target_mood': 'Neutral'
      },
      {
        'category': 'general',
        'text': "💤 حافظ على مواعيد نوم منتظمة لتحسين المزاج",
        'target_mood': 'Neutral'
      },

      // اقتراحات للطوارئ - نفس أسماء المود عندك
      {
        'category': 'emergency',
        'text': "🚨 اتصل فوراً بخط المساعدة النفسية: 920033360",
        'target_mood': 'EMERGENCY'
      },
      {
        'category': 'emergency',
        'text': "🏥 توجه لأقرب مستشفى أو مركز طبي فوراً",
        'target_mood': 'EMERGENCY'
      },

      // اقتراحات عالية الخطورة - نفس أسماء المود عندك
      {
        'category': 'high_risk',
        'text': "👥 تواصل مع شخص تثق به ولا تبقى وحيداً",
        'target_mood': 'HIGH_RISK'
      },
      {
        'category': 'high_risk',
        'text': "📞 يمكنك الاتصال بخط الدعم النفسي للمساعدة",
        'target_mood': 'HIGH_RISK'
      }
    ];

    for (final suggestion in defaultSuggestions) {
      await db.insert('suggestion_library', suggestion);
    }
  }

  static Future<void> _onUpgrade(Database db, int oldV, int newV) async {
    if (oldV < 6) {
      try {
        await db.execute("ALTER TABLE users ADD COLUMN character TEXT");
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE users ADD COLUMN isNew INTEGER DEFAULT 1");
      } catch (_) {}
      try {
        await db.execute("ALTER TABLE users ADD COLUMN created_at TEXT");
      } catch (_) {}
    }

    if (oldV < 7) {
      try {
        await db.execute("DROP TABLE IF EXISTS suggestions");
      } catch (_) {}

      await db.execute('''
        CREATE TABLE suggestion_library (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          category TEXT NOT NULL,
          text TEXT NOT NULL,
          target_mood TEXT NOT NULL
        )
      ''');

      await _populateSuggestionLibrary(db);
    }
  }
}
