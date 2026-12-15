import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../data/app_data.dart';
import '../models/culture_model.dart';
import '../models/hero_model.dart';
import '../models/quiz_model.dart';

/// Layanan manajemen basis data lokal SQLite untuk NusaLearn (100% offline).
/// Menyimpan data budaya, pahlawan, soal kuis, riwayat kuis, catatan belajar, dan bookmark.
class DatabaseService {
  static const String _dbName = 'nusalearn.db';
  static const int _dbVersion = 1;

  static Database? _database;
  static bool _isInitialized = false;

  /// Mengembalikan instance database aktif, atau null jika belum tersedia (misal: Web/Test).
  static Database? get database => _database;

  static bool get isReady => _isInitialized && _database != null;

  /// Inisialisasi database SQLite dan lakukan seeding data awal bila tabel masih kosong.
  static Future<void> init({String? customPath}) async {
    if (kIsWeb) return;
    if (_database != null) return;

    try {
      final dbPath = customPath ?? p.join(await getDatabasesPath(), _dbName);
      _database = await openDatabase(
        dbPath,
        version: _dbVersion,
        onCreate: _onCreate,
      );
      await _ensureSeeded(_database!);
      _isInitialized = true;
    } catch (e) {
      // Aman di lingkungan widget test / platform tanpa plugin sqflite aktif.
      debugPrint('DatabaseService init skipped: $e');
      _database = null;
      _isInitialized = false;
    }
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cultures (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        img TEXT NOT NULL,
        region TEXT NOT NULL,
        desc TEXT NOT NULL,
        details_json TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE heroes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        img TEXT NOT NULL,
        region TEXT NOT NULL,
        info TEXT NOT NULL,
        desc TEXT NOT NULL,
        fakta TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE quiz_questions (
        id INTEGER PRIMARY KEY,
        question TEXT NOT NULL,
        options_json TEXT NOT NULL,
        answer_index INTEGER NOT NULL,
        explanation TEXT NOT NULL,
        category TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE quiz_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        total_questions INTEGER NOT NULL,
        correct_answers INTEGER NOT NULL,
        score INTEGER NOT NULL,
        played_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE study_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_type TEXT NOT NULL,
        item_id TEXT NOT NULL,
        content TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE bookmarks (
        item_type TEXT NOT NULL,
        item_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        PRIMARY KEY (item_type, item_id)
      )
    ''');

    await _seedInitialData(db);
  }

  static Future<void> _ensureSeeded(Database db) async {
    final cultureCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM cultures'),
        ) ??
        0;
    if (cultureCount == 0) {
      await _seedInitialData(db);
    }
  }

  static Future<void> _seedInitialData(Database db) async {
    final batch = db.batch();

    for (final culture in AppData.cultures) {
      batch.insert(
        'cultures',
        culture.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    for (final hero in AppData.heroes) {
      batch.insert(
        'heroes',
        hero.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    for (final question in AppData.questions) {
      batch.insert(
        'quiz_questions',
        question.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  // --- QUERY DATA MATERI ---

  static Future<List<CultureItem>> getAllCultures() async {
    if (_database == null) return AppData.cultures;
    final rows = await _database!.query('cultures');
    if (rows.isEmpty) return AppData.cultures;
    return rows.map(CultureItem.fromMap).toList();
  }

  static Future<List<HeroItem>> getAllHeroes() async {
    if (_database == null) return AppData.heroes;
    final rows = await _database!.query('heroes');
    if (rows.isEmpty) return AppData.heroes;
    return rows.map(HeroItem.fromMap).toList();
  }

  static Future<List<QuizQuestion>> getQuizQuestions({String? category}) async {
    if (_database == null) {
      if (category == null || category == 'semua') {
        return AppData.questions;
      }
      return AppData.questions.where((q) => q.category == category).toList();
    }

    final rows = (category == null || category == 'semua')
        ? await _database!.query('quiz_questions')
        : await _database!.query(
            'quiz_questions',
            where: 'category = ?',
            whereArgs: [category],
          );

    if (rows.isEmpty) return AppData.questions;
    return rows.map(QuizQuestion.fromMap).toList();
  }

  // --- RIWAYAT KUIS ---

  static Future<int> insertQuizHistory({
    required String category,
    required int totalQuestions,
    required int correctAnswers,
    required int score,
  }) async {
    if (_database == null) return 0;
    return _database!.insert('quiz_history', {
      'category': category,
      'total_questions': totalQuestions,
      'correct_answers': correctAnswers,
      'score': score,
      'played_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> getQuizHistory({int limit = 20}) async {
    if (_database == null) return [];
    return _database!.query(
      'quiz_history',
      orderBy: 'id DESC',
      limit: limit,
    );
  }

  // --- BOOKMARK / FAVORIT ---

  static Future<bool> toggleBookmark(String itemType, String itemId) async {
    if (_database == null) return false;
    final existing = await _database!.query(
      'bookmarks',
      where: 'item_type = ? AND item_id = ?',
      whereArgs: [itemType, itemId],
    );

    if (existing.isNotEmpty) {
      await _database!.delete(
        'bookmarks',
        where: 'item_type = ? AND item_id = ?',
        whereArgs: [itemType, itemId],
      );
      return false;
    }

    await _database!.insert('bookmarks', {
      'item_type': itemType,
      'item_id': itemId,
      'created_at': DateTime.now().toIso8601String(),
    });
    return true;
  }

  static Future<bool> isBookmarked(String itemType, String itemId) async {
    if (_database == null) return false;
    final rows = await _database!.query(
      'bookmarks',
      where: 'item_type = ? AND item_id = ?',
      whereArgs: [itemType, itemId],
    );
    return rows.isNotEmpty;
  }

  static Future<Set<String>> getBookmarkedIds(String itemType) async {
    if (_database == null) return {};
    final rows = await _database!.query(
      'bookmarks',
      columns: ['item_id'],
      where: 'item_type = ?',
      whereArgs: [itemType],
    );
    return rows.map((r) => r['item_id'] as String).toSet();
  }

  // --- CATATAN BELAJAR (CRUD) ---

  static Future<int> saveStudyNote({
    int? id,
    required String itemType,
    required String itemId,
    required String content,
  }) async {
    if (_database == null) return 0;
    final now = DateTime.now().toIso8601String();
    if (id != null) {
      return _database!.update(
        'study_notes',
        {'content': content, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    return _database!.insert('study_notes', {
      'item_type': itemType,
      'item_id': itemId,
      'content': content,
      'updated_at': now,
    });
  }

  static Future<List<Map<String, dynamic>>> getStudyNotes(
    String itemType,
    String itemId,
  ) async {
    if (_database == null) return [];
    return _database!.query(
      'study_notes',
      where: 'item_type = ? AND item_id = ?',
      whereArgs: [itemType, itemId],
      orderBy: 'id DESC',
    );
  }

  static Future<int> deleteStudyNote(int id) async {
    if (_database == null) return 0;
    return _database!.delete(
      'study_notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Ringkasan jumlah baris pada tabel inti untuk diagnostik / pengujian.
  static Future<Map<String, int>> getTableCounts() async {
    if (_database == null) {
      return {
        'cultures': 0,
        'heroes': 0,
        'quiz_questions': 0,
        'quiz_history': 0,
        'study_notes': 0,
        'bookmarks': 0,
      };
    }

    Future<int> countTable(String table) async {
      return Sqflite.firstIntValue(
            await _database!.rawQuery('SELECT COUNT(*) FROM $table'),
          ) ??
          0;
    }

    return {
      'cultures': await countTable('cultures'),
      'heroes': await countTable('heroes'),
      'quiz_questions': await countTable('quiz_questions'),
      'quiz_history': await countTable('quiz_history'),
      'study_notes': await countTable('study_notes'),
      'bookmarks': await countTable('bookmarks'),
    };
  }

  static Future<void> close() async {
    await _database?.close();
    _database = null;
    _isInitialized = false;
  }
}
