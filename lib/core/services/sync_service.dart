import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import '../../data/database/database_helper.dart';
import '../../data/repositories/sync_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../core/providers/auth_providers.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'notification_service.dart';

class SyncService {
  final DatabaseHelper dbHelper;
  final SyncRepository syncRepo;
  final FlutterSecureStorage storage;

  /// Auth token para sincronización con el backend (cuenta online)
  String? authToken;

  final List<String> _syncTables = [
    'accounts',
    'categories',
    'transactions',
    'budgets',
    'savings_goals',
    'savings_contributions',
    'investments',
    'investment_operations',
    'rules',
  ];

  SyncService({
    required this.dbHelper,
    required this.syncRepo,
    required this.storage,
  });

  Future<void> syncAll(String baseUrl) async {
    final lastSyncStr = await storage.read(key: 'last_sync_timestamp') ?? '2000-01-01T00:00:00.000Z';
    final db = await dbHelper.database;
    
    // 1. PULL CHANGES FROM CLOUD
    try {
      final pullData = await syncRepo.pullChanges(baseUrl, lastSyncStr, authToken: authToken);
      final remoteChanges = pullData['data'] as Map<String, dynamic>? ?? {};

      await _applyCloudChangesToLocal(db, remoteChanges);
    } catch (e) {
      // Continuamos aunque falle el pull, para al menos intentar un push o avisar
      throw Exception('Error aplicando cambios de nube: $e');
    }

    // 2. PUSH LOCAL CHANGES TO CLOUD
    try {
      final localChanges = await _getChangesSince(db, lastSyncStr);
      await syncRepo.pushChanges(baseUrl, localChanges, authToken: authToken);
      
      // Update the sync timestamp
      await storage.write(key: 'last_sync_timestamp', value: DateTime.now().toUtc().toIso8601String());
    } catch (e) {
      throw Exception('Error subiendo cambios a la nube: $e');
    }
  }

  Future<Map<String, List<Map<String, dynamic>>>> _getChangesSince(Database db, String timestamp) async {
    final Map<String, List<Map<String, dynamic>>> changes = {};
    for (final table in _syncTables) {
      try {
        final result = await db.query(table, where: 'updated_at > ?', whereArgs: [timestamp]);
        changes[table] = result;
      } catch (e) {
        // Table may not have updated_at (e.g. old schema) — skip safely
        debugPrint('[SyncService] Skipping $table for sync: $e');
        changes[table] = [];
      }
    }
    return changes;
  }

  /// Register this device with the backend (uses a stable UUID stored in SecureStorage)
  Future<void> registerDevice(String baseUrl) async {
    if (kIsWeb) return;
    try {
      String? token = await storage.read(key: 'device_token');
      if (token == null || token.isEmpty) {
        // Generate a stable device UUID
        token = 'dev_${DateTime.now().millisecondsSinceEpoch.toRadixString(16)}';
        await storage.write(key: 'device_token', value: token);
      }
      final registrationUrl = baseUrl.replaceAll('/api/sync', '/api/device/register');
      await http.post(
        Uri.parse(registrationUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token, 'platform': 'flutter'}),
      ).timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('[SyncService] registerDevice error: $e');
    }
  }

  /// Poll for pending admin broadcasts and show them as local notifications
  Future<void> pollBroadcasts(String baseUrl) async {
    if (kIsWeb) return;
    try {
      final pollUrl = baseUrl.replaceAll('/api/sync', '/api/admin/broadcasts/pending');
      final response = await http.get(
        Uri.parse(pollUrl),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final broadcasts = (data['broadcasts'] as List<dynamic>?) ?? [];
        final notifRepo = NotificationRepository(dbHelper);
        for (final b in broadcasts) {
          final id = b['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString();
          final title = b['title'] as String? ?? 'Notificación';
          final body = b['body'] as String? ?? '';
          final payload = b['payload'] as String?;
          // Persist to local DB so it shows in the notifications screen
          await notifRepo.saveBroadcast(id: id, title: title, body: body, payload: payload);
          await LocalNotificationService.showNotification(
            id: id.hashCode & 0x7FFFFFFF,
            title: title,
            body: body,
            payload: payload,
          );
        }
      }
    } catch (e) {
      debugPrint('[SyncService] pollBroadcasts error: $e');
    }
  }

  Future<void> _applyCloudChangesToLocal(Database db, Map<String, dynamic> remoteChanges) async {
    await db.transaction((txn) async {
      for (final table in remoteChanges.keys) {
        if (!_syncTables.contains(table)) continue;
        
        final records = remoteChanges[table] as List<dynamic>;
        if (records.isEmpty) continue;
        
        for (final dynamic record in records) {
          final item = Map<String, dynamic>.from(record);
          final id = item['id'];
          final remoteUpdatedAtStr = item['updated_at'] ?? item['updatedAt'];
          
          if (id == null) continue;
          
          // Verificar si existe
          final existing = await txn.query(table, columns: ['updated_at'], where: 'id = ?', whereArgs: [id]);
          
          if (existing.isNotEmpty) {
            final localUpdatedAtStr = existing.first['updated_at'] as String;
            final localDate = DateTime.tryParse(localUpdatedAtStr) ?? DateTime(2000);
            final remoteDate = DateTime.tryParse(remoteUpdatedAtStr) ?? DateTime(2000);
            
            if (remoteDate.isAfter(localDate)) {
              // El del cloud es mas nuevo
              await txn.update(table, item, where: 'id = ?', whereArgs: [id]);
            }
          } else {
            // Insertar nuevo registro del cloud
            await txn.insert(table, item, conflictAlgorithm: ConflictAlgorithm.replace);
          }
        }
      }
    });
  }
}
