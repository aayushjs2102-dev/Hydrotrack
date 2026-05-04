import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

/// SQLite database manager for HydroTrack using sqflite.
/// Uses per-user database files to isolate data between accounts.
class AppDatabase {
  static Database? _database;
  static String? _currentUserId;
  static const int _dbVersion = 2;

  /// Set the current user ID. Call this on login/logout to switch databases.
  /// Passing null closes the current database (for sign-out).
  static Future<void> setUserId(String? userId) async {
    // If same user, do nothing
    if (userId == _currentUserId && _database != null) return;

    // Close existing database if open
    if (_database != null) {
      await _database!.close();
      _database = null;
    }

    _currentUserId = userId;
  }

  /// Get or create the database for the current user.
  static Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// Generate a user-specific database filename.
  static String _dbName() {
    if (_currentUserId != null && _currentUserId!.isNotEmpty) {
      return 'hydro_track_$_currentUserId.db';
    }
    // Fallback for unauthenticated state (should rarely happen)
    return 'hydro_track_default.db';
  }

  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName());

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE water_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount_ml REAL NOT NULL,
        beverage_type TEXT NOT NULL,
        logged_at TEXT NOT NULL,
        note TEXT,
        synced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_ml REAL NOT NULL,
        effective_from TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE reminder_configs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        time_of_day TEXT NOT NULL,
        days_of_week TEXT NOT NULL,
        is_enabled INTEGER DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE user_profile (
        id INTEGER PRIMARY KEY,
        name TEXT,
        weight_kg REAL,
        activity_level TEXT,
        unit_preference TEXT DEFAULT 'ml',
        theme_preference TEXT DEFAULT 'system'
      )
    ''');

    // Indexes for performance
    await db.execute(
        'CREATE INDEX idx_water_logs_logged_at ON water_logs(logged_at)');
    await db.execute(
        'CREATE INDEX idx_daily_goals_effective ON daily_goals(effective_from)');

    // Insert default user profile
    await db.insert('user_profile', {
      'id': 1,
      'unit_preference': 'ml',
      'theme_preference': 'system',
    });

    // v2: Notifications table
    await _createNotificationsTable(db);
  }

  static Future<void> _createNotificationsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        message TEXT NOT NULL,
        is_read INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        metadata TEXT
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_notif_created ON app_notifications(created_at)');
  }

  /// Handle database migrations.
  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createNotificationsTable(db);
    }
  }

  /// Delete all data (for Settings → Delete All).
  static Future<void> deleteAllData() async {
    final db = await database;
    await db.delete('water_logs');
    await db.delete('daily_goals');
    await db.delete('reminder_configs');
    await db.delete('app_notifications');
    await db.update('user_profile', {
      'name': null,
      'weight_kg': null,
      'activity_level': null,
      'unit_preference': 'ml',
      'theme_preference': 'system',
    });
  }
}
