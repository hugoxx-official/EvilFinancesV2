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
    // ── Auth endpoints ─────────────────────────────────────────────
    ..post('/api/auth/register', _authRegisterHandler)
    ..post('/api/auth/login', _authLoginHandler)
    ..get('/api/auth/me', _authMeHandler)
    // ── Sync endpoints ──────────────────────────────────────────────
    ..get('/api/sync', _syncStatusHandler)
    ..post('/api/sync/pull', _pullSyncHandler)
    ..post('/api/sync/push', _pushSyncHandler)
    // ── Device token registration ──────────────────────────────────
    ..post('/api/device/register', _registerDeviceHandler)
    ..get('/api/device/list', _listDevicesHandler)
    // ── Admin broadcast notifications ──────────────────────────────
    ..post('/api/admin/broadcast', _broadcastHandler)
    ..get('/api/admin/broadcasts', _listBroadcastsHandler)
    ..get('/api/admin/broadcasts/pending', _pendingBroadcastsHandler);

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

// ─── Auth Endpoints ───────────────────────────────────────────────────────────

/// POST /api/auth/register
/// Body: { display_name, email, password }
/// Returns: { token, display_name, email }
Future<Response> _authRegisterHandler(Request req) async {
  try {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final displayName = (body['display_name'] as String?)?.trim() ?? '';
    final email = (body['email'] as String?)?.trim().toLowerCase() ?? '';
    final password = body['password'] as String? ?? '';

    if (email.isEmpty || password.isEmpty) {
      return Response.badRequest(
        body: jsonEncode({'error': 'email y password son obligatorios'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    // Check if email already exists
    final existing = db.select('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.isNotEmpty) {
      return Response(409,
        body: jsonEncode({'error': 'Ya existe una cuenta con ese email'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    final id = _uuid();
    final token = _generateToken();
    final passwordHash = _hashPassword(password);
    final now = DateTime.now().toUtc().toIso8601String();

    db.execute(
      'INSERT INTO users (id, email, display_name, password_hash, token, created_at) VALUES (?, ?, ?, ?, ?, ?)',
      [id, email, displayName.isNotEmpty ? displayName : email, passwordHash, token, now],
    );

    print('[Auth] Nuevo usuario registrado: $email (id=$id)');
    return Response.ok(
      jsonEncode({'token': token, 'display_name': displayName, 'email': email, 'id': id}),
      headers: {'Content-Type': 'application/json'},
    );
  } catch (e) {
    return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
  }
}

/// POST /api/auth/login
/// Body: { email, password }
/// Returns: { token, display_name, email }
Future<Response> _authLoginHandler(Request req) async {
  try {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final email = (body['email'] as String?)?.trim().toLowerCase() ?? '';
    final password = body['password'] as String? ?? '';

    if (email.isEmpty || password.isEmpty) {
      return Response.badRequest(
        body: jsonEncode({'error': 'email y password son obligatorios'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    final rows = db.select('SELECT * FROM users WHERE email = ?', [email]);
    if (rows.isEmpty) {
      return Response(401,
        body: jsonEncode({'error': 'Email o contraseña incorrectos'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    final user = rows.first;
    final storedHash = user['password_hash'] as String;
    if (_hashPassword(password) != storedHash) {
      return Response(401,
        body: jsonEncode({'error': 'Email o contraseña incorrectos'}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    // Refresh token on login
    final newToken = _generateToken();
    db.execute('UPDATE users SET token = ? WHERE email = ?', [newToken, email]);

    print('[Auth] Login exitoso: $email');
    return Response.ok(
      jsonEncode({
        'token': newToken,
        'display_name': user['display_name'],
        'email': email,
        'id': user['id'],
      }),
      headers: {'Content-Type': 'application/json'},
    );
  } catch (e) {
    return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
  }
}

/// GET /api/auth/me  — verifica el token y devuelve info del usuario
Future<Response> _authMeHandler(Request req) async {
  final user = _getUserFromToken(req);
  if (user == null) {
    return Response(401,
      body: jsonEncode({'error': 'Token inválido o no proporcionado'}),
      headers: {'Content-Type': 'application/json'},
    );
  }
  return Response.ok(
    jsonEncode({'id': user['id'], 'display_name': user['display_name'], 'email': user['email']}),
    headers: {'Content-Type': 'application/json'},
  );
}

/// Extrae el usuario del header Authorization: Bearer <token>
/// Devuelve null si el token es inválido o no existe
Map<String, dynamic>? _getUserFromToken(Request req) {
  final authHeader = req.headers['authorization'] ?? req.headers['Authorization'] ?? '';
  if (!authHeader.startsWith('Bearer ')) return null;
  final token = authHeader.substring(7).trim();
  if (token.isEmpty) return null;
  final rows = db.select('SELECT * FROM users WHERE token = ?', [token]);
  if (rows.isEmpty) return null;
  return Map<String, dynamic>.from(rows.first);
}

String _generateToken() {
  final r = DateTime.now().microsecondsSinceEpoch;
  final rand = r ^ (r >> 13) ^ (r << 7);
  return rand.toRadixString(16).padLeft(16, '0') +
         DateTime.now().millisecondsSinceEpoch.toRadixString(16);
}

String _hashPassword(String password) {
  // Simple reproducible hash matching the Flutter client hash
  final input = 'evil_salt_v1_$password';
  final bytes = input.codeUnits;
  int hash = 0;
  for (final b in bytes) {
    hash = (hash * 31 + b) & 0xFFFFFFFF;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

/// Endpoint PULL:
/// La app manda su `last_sync_timestamp` del dispositivo.
/// El servidor le devuelve TODO lo que haya sido actualizado DESPUÉS de ese timestamp.
Future<Response> _pullSyncHandler(Request req) async {
  // Si se proporciona token, validarlo. Si no, permitir (retrocompatibilidad).
  final authHeader = req.headers['authorization'] ?? req.headers['Authorization'] ?? '';
  if (authHeader.isNotEmpty && _getUserFromToken(req) == null) {
    return Response(401,
      body: jsonEncode({'error': 'Token inválido'}),
      headers: {'Content-Type': 'application/json'},
    );
  }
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
  // Si se proporciona token, validarlo.
  final authHeader = req.headers['authorization'] ?? req.headers['Authorization'] ?? '';
  if (authHeader.isNotEmpty && _getUserFromToken(req) == null) {
    return Response(401,
      body: jsonEncode({'error': 'Token inválido'}),
      headers: {'Content-Type': 'application/json'},
    );
  }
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

// ─── /api/sync GET ────────────────────────────────────────────────────────────
Response _syncStatusHandler(Request req) {
  final tables = ['accounts', 'transactions', 'categories', 'budgets',
    'savings_goals', 'savings_contributions', 'investments',
    'investment_operations', 'rules'];
  final counts = <String, int>{};
  for (final t in tables) {
    try {
      final result = db.select('SELECT COUNT(*) as c FROM $t');
      counts[t] = result.first['c'] as int;
    } catch (_) {
      counts[t] = -1;
    }
  }
  return Response.ok(
    jsonEncode({
      'status': 'ok',
      'version': 'NeonFinance Sync API v1.0.0',
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'tables': counts,
    }),
    headers: {'Content-Type': 'application/json'},
  );
}

// ─── Device registration ──────────────────────────────────────────────────────
Future<Response> _registerDeviceHandler(Request req) async {
  try {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final token = body['token'] as String?;
    final platform = body['platform'] as String? ?? 'unknown';
    if (token == null || token.isEmpty) {
      return Response.badRequest(body: jsonEncode({'error': 'token requerido'}));
    }
    final now = DateTime.now().toUtc().toIso8601String();
    db.execute('''
      INSERT INTO device_tokens (id, token, platform, registered_at, last_seen)
      VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(token) DO UPDATE SET last_seen = ?, platform = ?
    ''', [_uuid(), token, platform, now, now, now, platform]);
    return Response.ok(
      jsonEncode({'status': 'registered', 'timestamp': now}),
      headers: {'Content-Type': 'application/json'},
    );
  } catch (e) {
    return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
  }
}

Future<Response> _listDevicesHandler(Request req) async {
  try {
    final rows = db.select('SELECT * FROM device_tokens ORDER BY last_seen DESC');
    final devices = rows.map((r) => Map<String, dynamic>.from(r)).toList();
    return Response.ok(
      jsonEncode({'devices': devices, 'count': devices.length}),
      headers: {'Content-Type': 'application/json'},
    );
  } catch (e) {
    return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
  }
}

// ─── Broadcast notifications ─────────────────────────────────────────────────
Future<Response> _broadcastHandler(Request req) async {
  try {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final title = body['title'] as String?;
    final broadcastBody = body['body'] as String?;
    if (title == null || broadcastBody == null) {
      return Response.badRequest(
          body: jsonEncode({'error': 'title y body son requeridos'}));
    }
    final payload = body['payload'] as String?;
    final now = DateTime.now().toUtc().toIso8601String();
    final id = _uuid();
    db.execute(
      'INSERT INTO admin_broadcasts (id, title, body, payload, sent_at, delivered) VALUES (?, ?, ?, ?, ?, 0)',
      [id, title, broadcastBody, payload, now],
    );
    // Log to console for dev visibility
    print('[Admin Broadcast] "$title": $broadcastBody (id=$id)');
    return Response.ok(
      jsonEncode({'status': 'queued', 'id': id, 'timestamp': now}),
      headers: {'Content-Type': 'application/json'},
    );
  } catch (e) {
    return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
  }
}

Future<Response> _listBroadcastsHandler(Request req) async {
  try {
    final rows = db.select('SELECT * FROM admin_broadcasts ORDER BY sent_at DESC LIMIT 50');
    final list = rows.map((r) => Map<String, dynamic>.from(r)).toList();
    return Response.ok(
      jsonEncode({'broadcasts': list, 'count': list.length}),
      headers: {'Content-Type': 'application/json'},
    );
  } catch (e) {
    return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
  }
}

Future<Response> _pendingBroadcastsHandler(Request req) async {
  try {
    final rows = db.select(
        'SELECT * FROM admin_broadcasts WHERE delivered = 0 ORDER BY sent_at ASC');
    final list = rows.map((r) => Map<String, dynamic>.from(r)).toList();
    // Mark all as delivered
    if (list.isNotEmpty) {
      db.execute('UPDATE admin_broadcasts SET delivered = 1 WHERE delivered = 0');
    }
    return Response.ok(
      jsonEncode({'broadcasts': list, 'count': list.length}),
      headers: {'Content-Type': 'application/json'},
    );
  } catch (e) {
    return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
  }
}

String _uuid() {
  final r = DateTime.now().microsecondsSinceEpoch;
  return r.toRadixString(16).padLeft(16, '0');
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

/// Safely adds a column to an existing table if it doesn't already exist.
void _addColumnIfMissing(String table, String column, String definition) {
  try {
    db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
  } catch (_) {
    // Column already exists — ignore
  }
}

void _initDatabase() {
  db = sqlite3.open(dbPath);
  
  // Tablas Core
  db.execute('''
    CREATE TABLE IF NOT EXISTS accounts (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL DEFAULT '',
      type TEXT NOT NULL,
      currency TEXT DEFAULT 'EUR',
      initial_balance REAL DEFAULT 0,
      current_balance REAL DEFAULT 0,
      color TEXT,
      icon TEXT,
      is_active INTEGER DEFAULT 1,
      is_visible INTEGER DEFAULT 1,
      sort_order INTEGER DEFAULT 0,
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');
  // Migrate existing accounts table — add missing columns safely
  _addColumnIfMissing('accounts', 'is_visible', 'INTEGER DEFAULT 1');
  _addColumnIfMissing('accounts', 'sort_order', 'INTEGER DEFAULT 0');
  _addColumnIfMissing('accounts', 'notes', 'TEXT');

  db.execute('''
    CREATE TABLE IF NOT EXISTS categories (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      parent_id TEXT,
      type TEXT NOT NULL,
      icon TEXT,
      color TEXT,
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
      subcategory_id TEXT,
      amount REAL NOT NULL,
      currency TEXT DEFAULT 'EUR',
      type TEXT NOT NULL,
      date TEXT NOT NULL,
      time TEXT,
      description TEXT,
      notes TEXT,
      tags TEXT,
      is_recurring INTEGER DEFAULT 0,
      recurring_id TEXT,
      is_favorite INTEGER DEFAULT 0,
      is_archived INTEGER DEFAULT 0,
      is_deleted INTEGER DEFAULT 0,
      deleted_at TEXT,
      import_id TEXT,
      import_source TEXT,
      attachments TEXT,
      split_parts TEXT,
      merchant TEXT,
      location TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');
  // Migrate existing transactions table
  _addColumnIfMissing('transactions', 'subcategory_id', 'TEXT');
  _addColumnIfMissing('transactions', 'currency', "TEXT DEFAULT 'EUR'");
  _addColumnIfMissing('transactions', 'time', 'TEXT');
  _addColumnIfMissing('transactions', 'tags', 'TEXT');
  _addColumnIfMissing('transactions', 'is_recurring', 'INTEGER DEFAULT 0');
  _addColumnIfMissing('transactions', 'is_favorite', 'INTEGER DEFAULT 0');
  _addColumnIfMissing('transactions', 'is_archived', 'INTEGER DEFAULT 0');
  _addColumnIfMissing('transactions', 'is_deleted', 'INTEGER DEFAULT 0');
  _addColumnIfMissing('transactions', 'deleted_at', 'TEXT');
  _addColumnIfMissing('transactions', 'import_source', 'TEXT');
  _addColumnIfMissing('transactions', 'split_parts', 'TEXT');
  _addColumnIfMissing('transactions', 'merchant', 'TEXT');
  _addColumnIfMissing('transactions', 'location', 'TEXT');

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
  
  // ── Users (auth) ─────────────────────────────────────────────────────────────
  db.execute('''
    CREATE TABLE IF NOT EXISTS users (
      id TEXT PRIMARY KEY,
      email TEXT NOT NULL UNIQUE,
      display_name TEXT NOT NULL DEFAULT '',
      password_hash TEXT NOT NULL,
      token TEXT NOT NULL,
      created_at TEXT NOT NULL
    )
  ''');

  // Device tokens & broadcasts
  db.execute('''
    CREATE TABLE IF NOT EXISTS device_tokens (
      id TEXT PRIMARY KEY,
      token TEXT NOT NULL UNIQUE,
      platform TEXT NOT NULL DEFAULT 'unknown',
      registered_at TEXT NOT NULL,
      last_seen TEXT NOT NULL
    )
  ''');

  db.execute('''
    CREATE TABLE IF NOT EXISTS admin_broadcasts (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      payload TEXT,
      sent_at TEXT NOT NULL,
      delivered INTEGER DEFAULT 0
    )
  ''');

  print('Base de datos SQLite sincronizada correctamente.');
}
