import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/app_notification.dart';

class NotificationRepository {
  final DatabaseHelper _dbHelper;
  NotificationRepository(this._dbHelper);

  Future<List<AppNotification>> getAll({int limit = 100}) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'notifications',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<List<AppNotification>> getUnread() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'notifications',
      where: 'is_read = 0',
      orderBy: 'created_at DESC',
    );
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<int> getUnreadCount() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('SELECT COUNT(*) as cnt FROM notifications WHERE is_read = 0');
    return (result.first['cnt'] as int?) ?? 0;
  }

  Future<void> insert(AppNotification notification) async {
    final db = await _dbHelper.database;
    await db.insert('notifications', notification.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> markAsRead(String id) async {
    final db = await _dbHelper.database;
    await db.update(
      'notifications',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markAllAsRead() async {
    final db = await _dbHelper.database;
    await db.update('notifications', {'is_read': 1});
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('notifications', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async {
    final db = await _dbHelper.database;
    await db.delete('notifications');
  }

  /// Saves a broadcast notification from the admin panel.
  Future<void> saveBroadcast({
    required String id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await insert(AppNotification(
      id: id,
      type: 'broadcast',
      title: title,
      message: body,
      data: payload,
      isRead: false,
      createdAt: DateTime.now(),
    ));
  }
}
