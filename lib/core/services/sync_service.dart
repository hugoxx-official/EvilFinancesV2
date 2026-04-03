import 'package:sqflite/sqflite.dart';
import '../../data/database/database_helper.dart';
import '../../data/repositories/sync_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SyncService {
  final DatabaseHelper dbHelper;
  final SyncRepository syncRepo;
  final FlutterSecureStorage storage;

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
      final pullData = await syncRepo.pullChanges(baseUrl, lastSyncStr);
      final remoteChanges = pullData['data'] as Map<String, dynamic>? ?? {};
      
      await _applyCloudChangesToLocal(db, remoteChanges);
    } catch (e) {
      // Continuamos aunque falle el pull, para al menos intentar un push o avisar
      throw Exception('Error aplicando cambios de nube: $e');
    }

    // 2. PUSH LOCAL CHANGES TO CLOUD
    try {
      final localChanges = await _getChangesSince(db, lastSyncStr);
      await syncRepo.pushChanges(baseUrl, localChanges);
      
      // Update the sync timestamp
      await storage.write(key: 'last_sync_timestamp', value: DateTime.now().toUtc().toIso8601String());
    } catch (e) {
      throw Exception('Error subiendo cambios a la nube: $e');
    }
  }

  Future<Map<String, List<Map<String, dynamic>>>> _getChangesSince(Database db, String timestamp) async {
    final Map<String, List<Map<String, dynamic>>> changes = {};
    for (final table in _syncTables) {
      final result = await db.query(table, where: 'updated_at > ?', whereArgs: [timestamp]);
      changes[table] = result;
    }
    return changes;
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
