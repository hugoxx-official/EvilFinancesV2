import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/sync_service.dart';
import '../../data/repositories/sync_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../data/database/database_helper.dart';
import 'database_providers.dart';
import 'auth_providers.dart';

// Sync Repository
final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepository();
});

// Secure Storage just for sync last stamp
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

// Sync Service combining repo and DB — injected with auth token if user has online account
final syncServiceProvider = Provider<SyncService>((ref) {
  final authState = ref.watch(authProvider);
  final service = SyncService(
    dbHelper: DatabaseHelper(),
    syncRepo: ref.watch(syncRepositoryProvider),
    storage: ref.watch(secureStorageProvider),
  );
  // If user has an online account, attach their token so sync requests are authenticated
  if (authState.user?.isOnlineAccount == true) {
    service.authToken = authState.user?.backendToken;
  }
  return service;
});

// Async Sync execution State
final executeSyncProvider = FutureProvider.autoDispose<void>((ref) async {
  final syncService = ref.watch(syncServiceProvider);
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  final url = await settingsRepo.getSetting('backend_url');
  final finalUrl = (url != null && url.isNotEmpty) ? url : 'http://127.0.0.1:8080/api/sync';

  await syncService.syncAll(finalUrl);
});
