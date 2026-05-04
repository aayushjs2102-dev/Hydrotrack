import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/models.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/constants/constants.dart';

/// Repository for water log operations.
class WaterLogRepository {
  Future<Database> get _db => AppDatabase.database;

  /// Insert a new water log entry.
  Future<int> insert(WaterLog log) async {
    final db = await _db;
    return db.insert('water_logs', log.toMap());
  }

  /// Delete a log entry by id.
  Future<int> delete(int id) async {
    final db = await _db;
    return db.delete('water_logs', where: 'id = ?', whereArgs: [id]);
  }

  /// Get all logs for a specific date, sorted by logged_at desc.
  Future<List<WaterLog>> getLogsForDate(DateTime date) async {
    final db = await _db;
    final start = DateHelpers.startOfDay(date).toIso8601String();
    final end = DateHelpers.endOfDay(date).toIso8601String();

    final maps = await db.query(
      'water_logs',
      where: 'logged_at BETWEEN ? AND ?',
      whereArgs: [start, end],
      orderBy: 'logged_at DESC',
    );

    return maps.map((m) => WaterLog.fromMap(m)).toList();
  }

  /// Get total ml intake for a specific date.
  Future<double> getTotalForDate(DateTime date) async {
    final db = await _db;
    final start = DateHelpers.startOfDay(date).toIso8601String();
    final end = DateHelpers.endOfDay(date).toIso8601String();

    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount_ml), 0) as total FROM water_logs WHERE logged_at BETWEEN ? AND ?',
      [start, end],
    );

    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Get daily totals for a date range (for week/month views).
  Future<Map<DateTime, double>> getDailyTotals(
      DateTime start, DateTime end) async {
    final db = await _db;
    final startStr = DateHelpers.startOfDay(start).toIso8601String();
    final endStr = DateHelpers.endOfDay(end).toIso8601String();

    final results = await db.rawQuery('''
      SELECT DATE(logged_at) as day, SUM(amount_ml) as total
      FROM water_logs
      WHERE logged_at BETWEEN ? AND ?
      GROUP BY DATE(logged_at)
    ''', [startStr, endStr]);

    final map = <DateTime, double>{};
    for (final row in results) {
      final day = DateTime.parse(row['day'] as String);
      map[DateHelpers.startOfDay(day)] = (row['total'] as num).toDouble();
    }
    return map;
  }

  /// Get hourly breakdown for a date (for hourly bar chart).
  Future<Map<int, double>> getHourlyBreakdown(DateTime date) async {
    final db = await _db;
    final start = DateHelpers.startOfDay(date).toIso8601String();
    final end = DateHelpers.endOfDay(date).toIso8601String();

    final results = await db.rawQuery('''
      SELECT CAST(strftime('%H', logged_at) AS INTEGER) as hour, SUM(amount_ml) as total
      FROM water_logs
      WHERE logged_at BETWEEN ? AND ?
      GROUP BY hour
    ''', [start, end]);

    final map = <int, double>{};
    for (final row in results) {
      map[(row['hour'] as num).toInt()] = (row['total'] as num).toDouble();
    }
    return map;
  }

  /// Get beverage breakdown for a date.
  Future<Map<BeverageType, double>> getBeverageBreakdown(DateTime date) async {
    final db = await _db;
    final start = DateHelpers.startOfDay(date).toIso8601String();
    final end = DateHelpers.endOfDay(date).toIso8601String();

    final results = await db.rawQuery('''
      SELECT beverage_type, SUM(amount_ml) as total
      FROM water_logs
      WHERE logged_at BETWEEN ? AND ?
      GROUP BY beverage_type
    ''', [start, end]);

    final map = <BeverageType, double>{};
    for (final row in results) {
      final type = BeverageType.values.firstWhere(
        (e) => e.name == row['beverage_type'],
        orElse: () => BeverageType.water,
      );
      map[type] = (row['total'] as num).toDouble();
    }
    return map;
  }

  /// Get all logs for CSV export.
  Future<List<WaterLog>> getAllLogs() async {
    final db = await _db;
    final maps = await db.query('water_logs', orderBy: 'logged_at DESC');
    return maps.map((m) => WaterLog.fromMap(m)).toList();
  }

  /// Get the streak count (consecutive days meeting goal).
  Future<int> getStreak(double goalMl) async {
    int streak = 0;
    DateTime checkDate = DateHelpers.startOfDay(DateTime.now());

    while (true) {
      final total = await getTotalForDate(checkDate);
      if (total >= goalMl) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }
}

/// Repository for daily goal operations.
class DailyGoalRepository {
  Future<Database> get _db => AppDatabase.database;

  /// Set a new daily goal.
  Future<int> setGoal(DailyGoal goal) async {
    final db = await _db;
    return db.insert('daily_goals', goal.toMap());
  }

  /// Get the current active goal.
  Future<double> getCurrentGoal() async {
    final db = await _db;
    final result = await db.query(
      'daily_goals',
      orderBy: 'effective_from DESC',
      limit: 1,
    );

    if (result.isEmpty) return kDefaultGoalMl;
    return DailyGoal.fromMap(result.first).goalMl;
  }

  /// Update goal amount.
  Future<void> updateGoal(double goalMl) async {
    final db = await _db;
    final today = DateHelpers.startOfDay(DateTime.now())
        .toIso8601String()
        .split('T')
        .first;

    // Check if there's a goal for today already
    final existing = await db.query(
      'daily_goals',
      where: 'effective_from = ?',
      whereArgs: [today],
    );

    if (existing.isNotEmpty) {
      await db.update(
        'daily_goals',
        {'goal_ml': goalMl},
        where: 'effective_from = ?',
        whereArgs: [today],
      );
    } else {
      await db.insert('daily_goals', {
        'goal_ml': goalMl,
        'effective_from': today,
      });
    }
  }
}

/// Repository for reminder configuration operations.
class ReminderRepository {
  Future<Database> get _db => AppDatabase.database;

  Future<int> insert(ReminderConfig config) async {
    final db = await _db;
    return db.insert('reminder_configs', config.toMap());
  }

  Future<int> update(ReminderConfig config) async {
    final db = await _db;
    return db.update(
      'reminder_configs',
      config.toMap(),
      where: 'id = ?',
      whereArgs: [config.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _db;
    return db.delete('reminder_configs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<ReminderConfig>> getAll() async {
    final db = await _db;
    final maps = await db.query('reminder_configs', orderBy: 'time_of_day ASC');
    return maps.map((m) => ReminderConfig.fromMap(m)).toList();
  }

  Future<void> toggleEnabled(int id, bool enabled) async {
    final db = await _db;
    await db.update(
      'reminder_configs',
      {'is_enabled': enabled ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

/// Repository for user profile operations.
class UserProfileRepository {
  Future<Database> get _db => AppDatabase.database;

  Future<UserProfile> getProfile() async {
    final db = await _db;
    final maps = await db.query('user_profile', where: 'id = ?', whereArgs: [1]);

    if (maps.isEmpty) {
      return const UserProfile();
    }
    return UserProfile.fromMap(maps.first);
  }

  Future<void> updateProfile(UserProfile profile) async {
    final db = await _db;
    await db.update(
      'user_profile',
      profile.toMap(),
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  Future<void> updateField(String field, dynamic value) async {
    final db = await _db;
    await db.update(
      'user_profile',
      {field: value},
      where: 'id = ?',
      whereArgs: [1],
    );
  }
}
