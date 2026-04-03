import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';
import 'package:sqlite3/sqlite3.dart';

// Constantes
const dbPath = 'central_sync.db';

// El motor de Base de Datos
late final Database db;

void main(List<String> args) async {
  // Inicialización de la base de datos
  _initDatabase();
  
  // Router principal
  final router = Router()
    ..get('/', _rootHandler)
    ..post('/api/sync/pull', _pullSyncHandler)
    ..post('/api/sync/push', _pushSyncHandler);

  // Middlewares
  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(corsHeaders())
      .addHandler(router.call);

  // Arrancar Servidor
  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final server = await serve(handler, InternetAddress.anyIPv4, port);
  print('Servidor de Sincronización NeonFinance corriendo en http://${server.address.host}:${server.port}');
}

Response _rootHandler(Request req) {
  return Response.ok('NeonFinance Sync API v1.0.0 is running!\n');
}

/// Endpoint PULL: 
/// La app manda su `last_sync_timestamp` del dispositivo.
/// El servidor le devuelve TODO lo que haya sido actualizado DESPUÉS de ese timestamp.
Future<Response> _pullSyncHandler(Request req) async {
  try {
    final payload = await req.readAsString();
    final data = jsonDecode(payload);
    
    final lastSyncStr = data['last_sync_timestamp'] as String?;
    if (lastSyncStr == null) {
      return Response.badRequest(body: jsonEncode({'error': 'Falta last_sync_timestamp'}));
    }
    
    // Convertir el string ISO a un comparable directo (SQLite en Dart puede filtrar por texto si usamos formato YYYY-MM-DD HH:MM:SS)
    // Extraemos todas las tablas
    final Map<String, List<Map<String, dynamic>>> changes = {
      'accounts': _getChangesSince('accounts', lastSyncStr),
      'transactions': _getChangesSince('transactions', lastSyncStr),
      'categories': _getChangesSince('categories', lastSyncStr),
      'budgets': _getChangesSince('budgets', lastSyncStr),
      'savings_goals': _getChangesSince('savings_goals', lastSyncStr),
      'savings_contributions': _getChangesSince('savings_contributions', lastSyncStr),
      'investments': _getChangesSince('investments', lastSyncStr),
      'investment_operations': _getChangesSince('investment_operations', lastSyncStr),
      'rules': _getChangesSince('rules', lastSyncStr),
    };
    
    return Response.ok(jsonEncode({
      'status': 'success',
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'data': changes
    }), headers: {'Content-Type': 'application/json'});
  } catch (e) {
    print('Error en Pull Sync: $e');
    return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
  }
}

/// Endpoint PUSH:
/// La App manda un diccionario con listas de objetos modificados localmente.
/// El servidor compara los `updated_at` y guarda la versión más reciente.
Future<Response> _pushSyncHandler(Request req) async {
  try {
    final payload = await req.readAsString();
    final data = jsonDecode(payload);
    final changes = data['data'] as Map<String, dynamic>? ?? {};
    
    // Iniciar Transacción para procesar todo el push como un bloque
    db.execute('BEGIN TRANSACTION;');
    
    for (final table in changes.keys) {
      final records = changes[table] as List<dynamic>;
      if (records.isEmpty) continue;
      
      for (final record in records) {
        final Map<String, dynamic> item = record;
        final id = item['id'];
        final updatedAt = item['updated_at'] ?? item['updatedAt']; // Dependiendo del naming de json del client
        
        if (id == null) continue; // No safety sin ID
        
        // Comprobar si existe en servidor y si es más antiguo
        final existing = db.select('SELECT updated_at FROM $table WHERE id = ?', [id]);
        if (existing.isNotEmpty) {
          final serverDateStr = existing.first['updated_at'] as String;
          final serverDate = DateTime.tryParse(serverDateStr) ?? DateTime(2000);
          final clientDate = DateTime.tryParse(updatedAt) ?? DateTime(2000);
          
          if (clientDate.isBefore(serverDate) || clientDate.isAtSameMomentAs(serverDate)) {
            // El servidor ya tiene una versión igual o más nueva. Ignoramos este push.
            continue;
          }
          
          // Es más nuevo, hacemos UPDATE
          _updateRecord(table, item);
        } else {
          // No existe, hacemos INSERT
          _insertRecord(table, item);
        }
      }
    }
    
    db.execute('COMMIT;');
    
    return Response.ok(jsonEncode({
      'status': 'success',
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    }), headers: {'Content-Type': 'application/json'});
  } catch (e) {
    db.execute('ROLLBACK;');
    print('Error en Push Sync: $e');
    return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
  }
}

// -----------------------------------------------------
// Helper Methods DB
// -----------------------------------------------------

List<Map<String, dynamic>> _getChangesSince(String table, String timestamp) {
  try {
    // Retorna los registros donde updated_at > timestamp
    final result = db.select('SELECT * FROM $table WHERE updated_at > ?', [timestamp]);
    return result.map((row) => Map<String, dynamic>.from(row)).toList();
  } catch (e) {
    // Si la tabla no existe por esquema, fallará silencioso para devolver vacio
    print('Warning: getChangesSince en tabla $table. Detalles: $e');
    return [];
  }
}

void _insertRecord(String table, Map<String, dynamic> item) {
  final keys = item.keys.toList();
  final vals = item.values.toList();
  final placeholders = List.filled(keys.length, '?').join(', ');
  final stmt = 'INSERT INTO $table (${keys.join(', ')}) VALUES ($placeholders)';
  db.execute(stmt, vals);
}

void _updateRecord(String table, Map<String, dynamic> item) {
  final id = item['id'];
  final updates = <String>[];
  final args = <Object?>[];
  
  item.forEach((k, v) {
    if (k != 'id') {
      updates.add('$k = ?');
      args.add(v);
    }
  });
  args.add(id); // Para el WHERE
  
  final stmt = 'UPDATE $table SET ${updates.join(', ')} WHERE id = ?';
  db.execute(stmt, args);
}

// -----------------------------------------------------
// DATABASE SCHEMA
// -----------------------------------------------------

void _initDatabase() {
  db = sqlite3.open(dbPath);
  
  // Tablas Core
  db.execute('''
    CREATE TABLE IF NOT EXISTS accounts (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      currency TEXT DEFAULT 'EUR',
      initial_balance REAL DEFAULT 0,
      current_balance REAL DEFAULT 0,
      color TEXT,
      icon TEXT,
      is_active INTEGER DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  db.execute('''
    CREATE TABLE IF NOT EXISTS categories (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      parent_id TEXT,
      type TEXT NOT NULL,
      icon TEXT NOT NULL,
      color TEXT NOT NULL,
      sort_order INTEGER DEFAULT 0,
      is_system INTEGER DEFAULT 0,
      is_active INTEGER DEFAULT 1,
      keywords TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  db.execute('''
    CREATE TABLE IF NOT EXISTS transactions (
      id TEXT PRIMARY KEY,
      account_id TEXT NOT NULL,
      to_account_id TEXT,
      category_id TEXT,
      amount REAL NOT NULL,
      type TEXT NOT NULL,
      date TEXT NOT NULL,
      description TEXT,
      notes TEXT,
      status TEXT DEFAULT 'completed',
      recurring_id TEXT,
      import_id TEXT,
      attachments TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  // Metas y Presupuestos
  db.execute('''
    CREATE TABLE IF NOT EXISTS budgets (
      id TEXT PRIMARY KEY,
      name TEXT,
      category_id TEXT,
      amount REAL NOT NULL,
      period TEXT NOT NULL,
      month INTEGER,
      year INTEGER NOT NULL,
      spent REAL DEFAULT 0,
      alert_threshold REAL DEFAULT 0.8,
      is_active INTEGER DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  db.execute('''
    CREATE TABLE IF NOT EXISTS savings_goals (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      description TEXT,
      target_amount REAL NOT NULL,
      current_amount REAL DEFAULT 0,
      deadline TEXT,
      icon TEXT,
      color TEXT,
      priority INTEGER DEFAULT 0,
      is_completed INTEGER DEFAULT 0,
      is_active INTEGER DEFAULT 1,
      account_id TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');
  
  db.execute('''
    CREATE TABLE IF NOT EXISTS savings_contributions (
      id TEXT PRIMARY KEY,
      goal_id TEXT NOT NULL,
      amount REAL NOT NULL,
      date TEXT NOT NULL,
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  // Inversiones
  db.execute('''
    CREATE TABLE IF NOT EXISTS investments (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      ticker TEXT,
      type TEXT NOT NULL,
      account_id TEXT,
      total_invested REAL DEFAULT 0,
      current_value REAL DEFAULT 0,
      units REAL DEFAULT 0,
      avg_price REAL DEFAULT 0,
      currency TEXT DEFAULT 'EUR',
      notes TEXT,
      is_active INTEGER DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  db.execute('''
    CREATE TABLE IF NOT EXISTS investment_operations (
      id TEXT PRIMARY KEY,
      investment_id TEXT NOT NULL,
      type TEXT NOT NULL,
      amount REAL NOT NULL,
      units REAL,
      price_per_unit REAL,
      fees REAL DEFAULT 0,
      date TEXT NOT NULL,
      notes TEXT,
      import_id TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  // Reglas
  db.execute('''
    CREATE TABLE IF NOT EXISTS rules (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        condition_field TEXT DEFAULT 'description',
        condition_operator TEXT DEFAULT 'contains',
        condition_value TEXT NOT NULL,
        action_type TEXT DEFAULT 'set_category',
        action_value TEXT NOT NULL,
        times_applied INTEGER DEFAULT 0,
        is_active INTEGER DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
    )
  ''');
  
  print('Base de datos SQLite sincronizada correctamente.');
}
