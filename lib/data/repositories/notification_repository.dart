import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/notification_model.dart';

/// Repository for in-app notifications stored in SQLite.
class NotificationRepository {
  Future<Database> get _db => AppDatabase.database;

  /// Insert a new notification.
  Future<int> insert(AppNotification notification) async {
    final db = await _db;
    return db.insert('app_notifications', notification.toMap());
  }

  /// Get all notifications, newest first.
  Future<List<AppNotification>> getAll({int limit = 50}) async {
    final db = await _db;
    final rows = await db.query(
      'app_notifications',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map((r) => AppNotification.fromMap(r)).toList();
  }

  /// Get the count of unread notifications.
  Future<int> unreadCount() async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM app_notifications WHERE is_read = 0',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Mark a single notification as read.
  Future<void> markRead(int id) async {
    final db = await _db;
    await db.update(
      'app_notifications',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Mark all notifications as read.
  Future<void> markAllRead() async {
    final db = await _db;
    await db.update('app_notifications', {'is_read': 1});
  }

  /// Delete a notification by ID.
  Future<void> delete(int id) async {
    final db = await _db;
    await db.delete('app_notifications', where: 'id = ?', whereArgs: [id]);
  }

  /// Delete all notifications.
  Future<void> deleteAll() async {
    final db = await _db;
    await db.delete('app_notifications');
  }
}
