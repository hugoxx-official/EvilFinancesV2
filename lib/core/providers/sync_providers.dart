import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/sync_service.dart';
import '../../data/repositories/sync_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../data/database/database_helper.dart';
import 'database_providers.dart';

// Sync Repository
final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepository();
});

// Secure Storage just for sync last stamp
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

// Sync Service combining repo and DB
final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    dbHelper: DatabaseHelper(),
    syncRepo: ref.watch(syncRepositoryProvider),
    storage: ref.watch(secureStorageProvider),
  );
});

// Async Sync execution State
final executeSyncProvider = FutureProvider.autoDispose<void>((ref) async {
  final syncService = ref.watch(syncServiceProvider);
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  final url = await settingsRepo.getSetting('backend_url');
  final finalUrl = (url != null && url.isNotEmpty) ? url : 'http://127.0.0.1:8080/api/sync';

  await syncService.syncAll(finalUrl);
});
