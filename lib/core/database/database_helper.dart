import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('spendarc.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Transactions table
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        category TEXT NOT NULL,
        isSynced INTEGER NOT NULL DEFAULT 0,
        categoryLimit REAL NOT NULL DEFAULT 0.0
      )
    ''');

    // Sync Queue table for offline mutations
    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transactionId TEXT NOT NULL,
        action TEXT NOT NULL, -- 'CREATE' or 'DELETE'
        payload TEXT NOT NULL, -- JSON string of the transaction
        timestamp INTEGER NOT NULL
      )
    ''');

    // Budgets table
    await db.execute('''
      CREATE TABLE budgets (
        category TEXT PRIMARY KEY,
        categoryLimit REAL NOT NULL
      )
    ''');

    // Insert default overall budget
    await db.insert('budgets', {'category': 'All', 'categoryLimit': 2000.0});
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute('ALTER TABLE transactions ADD COLUMN categoryLimit REAL NOT NULL DEFAULT 0.0');
      } catch (_) {}

      await db.execute('''
        CREATE TABLE budgets (
          category TEXT PRIMARY KEY,
          categoryLimit REAL NOT NULL
        )
      ''');

      await db.insert('budgets', {'category': 'All', 'categoryLimit': 2000.0});
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
