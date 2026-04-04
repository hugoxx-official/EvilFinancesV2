import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// SQLite database helper — singleton for the entire app
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path;
    if (kIsWeb) {
      path = 'neon_finance_web.db';
    } else {
      final dbPath = await getDatabasesPath();
      path = join(dbPath, 'neon_finance.db');
    }

    return await openDatabase(
      path,
      version: 6,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // ═══════════════════════════════════════════
    // ACCOUNTS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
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

    // ═══════════════════════════════════════════
    // CATEGORIES
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE categories (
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
        investment_link_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (parent_id) REFERENCES categories(id) ON DELETE SET NULL
      )
    ''');

    // ═══════════════════════════════════════════
    // TRANSACTIONS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        currency TEXT DEFAULT 'EUR',
        description TEXT,
        notes TEXT,
        date TEXT NOT NULL,
        time TEXT,
        account_id TEXT NOT NULL,
        to_account_id TEXT,
        category_id TEXT,
        subcategory_id TEXT,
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
        updated_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts(id),
        FOREIGN KEY (to_account_id) REFERENCES accounts(id),
        FOREIGN KEY (category_id) REFERENCES categories(id),
        FOREIGN KEY (recurring_id) REFERENCES recurring_transactions(id),
        FOREIGN KEY (import_id) REFERENCES imports(id)
      )
    ''');

    // ═══════════════════════════════════════════
    // BUDGETS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE budgets (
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
        is_recurring INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
      )
    ''');

    // ═══════════════════════════════════════════
    // SAVINGS GOALS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE savings_goals (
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
        updated_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts(id)
      )
    ''');

    // ═══════════════════════════════════════════
    // SAVINGS CONTRIBUTIONS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE savings_contributions (
        id TEXT PRIMARY KEY,
        goal_id TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (goal_id) REFERENCES savings_goals(id) ON DELETE CASCADE
      )
    ''');

    // ═══════════════════════════════════════════
    // INVESTMENTS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE investments (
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
        updated_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts(id)
      )
    ''');

    // ═══════════════════════════════════════════
    // INVESTMENT OPERATIONS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE investment_operations (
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
        FOREIGN KEY (investment_id) REFERENCES investments(id) ON DELETE CASCADE,
        FOREIGN KEY (import_id) REFERENCES imports(id)
      )
    ''');

    // ═══════════════════════════════════════════
    // RECURRING TRANSACTIONS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE recurring_transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        description TEXT,
        category_id TEXT,
        account_id TEXT NOT NULL,
        frequency TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT,
        next_date TEXT,
        last_executed TEXT,
        is_active INTEGER DEFAULT 1,
        auto_create INTEGER DEFAULT 0,
        reminder_days INTEGER DEFAULT 3,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id),
        FOREIGN KEY (account_id) REFERENCES accounts(id)
      )
    ''');

    // ═══════════════════════════════════════════
    // RULES
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE rules (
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

    // ═══════════════════════════════════════════
    // IMPORTS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE imports (
        id TEXT PRIMARY KEY,
        source TEXT NOT NULL,
        filename TEXT,
        file_path TEXT,
        status TEXT DEFAULT 'pending',
        total_records INTEGER DEFAULT 0,
        imported_records INTEGER DEFAULT 0,
        duplicates_found INTEGER DEFAULT 0,
        errors INTEGER DEFAULT 0,
        column_mapping TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        completed_at TEXT
      )
    ''');

    // ═══════════════════════════════════════════
    // SETTINGS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        type TEXT DEFAULT 'string',
        updated_at TEXT NOT NULL
      )
    ''');

    // ═══════════════════════════════════════════
    // NOTIFICATIONS
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE notifications (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        message TEXT,
        data TEXT,
        is_read INTEGER DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // ═══════════════════════════════════════════
    // DEVICE TOKENS & BROADCAST
    // ═══════════════════════════════════════════
    await db.execute('''
      CREATE TABLE device_tokens (
        id TEXT PRIMARY KEY,
        token TEXT NOT NULL UNIQUE,
        platform TEXT NOT NULL DEFAULT 'unknown',
        registered_at TEXT NOT NULL,
        last_seen TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE admin_broadcasts (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        payload TEXT,
        sent_at TEXT NOT NULL,
        delivered INTEGER DEFAULT 0
      )
    ''');

    // ═══════════════════════════════════════════
    // INDEXES
    // ═══════════════════════════════════════════
    await db.execute('CREATE INDEX idx_transactions_date ON transactions(date)');
    await db.execute('CREATE INDEX idx_transactions_account ON transactions(account_id)');
    await db.execute('CREATE INDEX idx_transactions_category ON transactions(category_id)');
    await db.execute('CREATE INDEX idx_transactions_type ON transactions(type)');
    await db.execute('CREATE INDEX idx_transactions_deleted ON transactions(is_deleted)');
    await db.execute('CREATE INDEX idx_categories_parent ON categories(parent_id)');
    await db.execute('CREATE INDEX idx_categories_type ON categories(type)');
    await db.execute('CREATE INDEX idx_budgets_period ON budgets(year, month)');
    await db.execute('CREATE INDEX idx_investment_ops ON investment_operations(investment_id)');

    // ═══════════════════════════════════════════
    // SEED DATA
    // ═══════════════════════════════════════════
    await _seedData(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // v1 → v2: add missing columns that may be absent in old installs
    if (oldVersion < 2) {
      // Add updated_at to savings_contributions (was missing, breaks sync)
      try {
        await db.execute(
            "ALTER TABLE savings_contributions ADD COLUMN updated_at TEXT NOT NULL DEFAULT ''");
        // Backfill from created_at
        await db.execute(
            "UPDATE savings_contributions SET updated_at = created_at WHERE updated_at = ''");
      } catch (_) {} // already exists in fresh installs

      // Ensure category_id in transactions (safety net for very old schemas)
      try {
        await db.execute('ALTER TABLE transactions ADD COLUMN category_id TEXT');
      } catch (_) {}

      // Ensure subcategory_id in transactions
      try {
        await db.execute('ALTER TABLE transactions ADD COLUMN subcategory_id TEXT');
      } catch (_) {}
    }

    // v2 → v3: add device_tokens table for push notification broadcasts
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS device_tokens (
          id TEXT PRIMARY KEY,
          token TEXT NOT NULL UNIQUE,
          platform TEXT NOT NULL DEFAULT 'unknown',
          registered_at TEXT NOT NULL,
          last_seen TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS admin_broadcasts (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          body TEXT NOT NULL,
          payload TEXT,
          sent_at TEXT NOT NULL,
          delivered INTEGER DEFAULT 0
        )
      ''');
    }

    // v3 → v4: ensure all potentially missing columns exist in old DBs
    if (oldVersion < 4) {
      // accounts — name may be missing in very old schemas
      try { await db.execute("ALTER TABLE accounts ADD COLUMN name TEXT NOT NULL DEFAULT ''"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN currency TEXT DEFAULT 'EUR'"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN initial_balance REAL DEFAULT 0"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN current_balance REAL DEFAULT 0"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN color TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN icon TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN is_active INTEGER DEFAULT 1"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN is_visible INTEGER DEFAULT 1"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN sort_order INTEGER DEFAULT 0"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN notes TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE accounts ADD COLUMN updated_at TEXT NOT NULL DEFAULT ''"); } catch (_) {}

      // transactions — additional columns
      try { await db.execute("ALTER TABLE transactions ADD COLUMN subcategory_id TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN tags TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN is_recurring INTEGER DEFAULT 0"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN recurring_id TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN is_favorite INTEGER DEFAULT 0"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN is_archived INTEGER DEFAULT 0"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN is_deleted INTEGER DEFAULT 0"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN deleted_at TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN import_id TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN import_source TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN attachments TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN split_parts TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN merchant TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN location TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN to_account_id TEXT"); } catch (_) {}
      try { await db.execute("ALTER TABLE transactions ADD COLUMN time TEXT"); } catch (_) {}

      // notifications table — may not exist in v1/v2
      await db.execute('''
        CREATE TABLE IF NOT EXISTS notifications (
          id TEXT PRIMARY KEY,
          type TEXT NOT NULL,
          title TEXT NOT NULL,
          message TEXT,
          data TEXT,
          is_read INTEGER DEFAULT 0,
          created_at TEXT NOT NULL
        )
      ''');

      // investment_operations — updated_at for sync
      try { await db.execute("ALTER TABLE investment_operations ADD COLUMN updated_at TEXT"); } catch (_) {}

      // recurring_transactions — any missing cols
      try { await db.execute("ALTER TABLE recurring_transactions ADD COLUMN auto_create INTEGER DEFAULT 0"); } catch (_) {}
      try { await db.execute("ALTER TABLE recurring_transactions ADD COLUMN reminder_days INTEGER DEFAULT 3"); } catch (_) {}
    }

    // v4 → v5: investment link on categories
    if (oldVersion < 5) {
      try { await db.execute("ALTER TABLE categories ADD COLUMN investment_link_id TEXT"); } catch (_) {}
    }

    // v5 → v6: recurring budgets support
    if (oldVersion < 6) {
      try { await db.execute("ALTER TABLE budgets ADD COLUMN is_recurring INTEGER DEFAULT 0"); } catch (_) {}
    }
  }

  Future<void> _seedData(Database db) async {
    final now = DateTime.now().toIso8601String();

    // Default accounts
    await db.insert('accounts', {
      'id': 'acc_bank_main',
      'name': 'Cuenta Principal',
      'type': 'bank',
      'currency': 'EUR',
      'initial_balance': 0,
      'current_balance': 0,
      'color': '#3B82F6',
      'icon': 'account_balance',
      'is_active': 1,
      'is_visible': 1,
      'sort_order': 0,
      'created_at': now,
      'updated_at': now,
    });

    await db.insert('accounts', {
      'id': 'acc_cash',
      'name': 'Efectivo',
      'type': 'cash',
      'currency': 'EUR',
      'initial_balance': 0,
      'current_balance': 0,
      'color': '#10B981',
      'icon': 'payments',
      'is_active': 1,
      'is_visible': 1,
      'sort_order': 1,
      'created_at': now,
      'updated_at': now,
    });

    await db.insert('accounts', {
      'id': 'acc_savings',
      'name': 'Cuenta Ahorro',
      'type': 'savings',
      'currency': 'EUR',
      'initial_balance': 0,
      'current_balance': 0,
      'color': '#F59E0B',
      'icon': 'savings',
      'is_active': 1,
      'is_visible': 1,
      'sort_order': 2,
      'created_at': now,
      'updated_at': now,
    });

    await db.insert('accounts', {
      'id': 'acc_broker',
      'name': 'Trade Republic',
      'type': 'broker',
      'currency': 'EUR',
      'initial_balance': 0,
      'current_balance': 0,
      'color': '#A855F7',
      'icon': 'trending_up',
      'is_active': 1,
      'is_visible': 1,
      'sort_order': 3,
      'created_at': now,
      'updated_at': now,
    });

    // Default expense categories
    final expenseCategories = [
      {'id': 'cat_food', 'name': 'Alimentación', 'icon': 'restaurant', 'color': '#F59E0B', 'keywords': '["mercadona","lidl","aldi","carrefour","supermercado","comida"]'},
      {'id': 'cat_transport', 'name': 'Transporte', 'icon': 'directions_car', 'color': '#3B82F6', 'keywords': '["gasolina","parking","metro","bus","taxi","uber","cabify"]'},
      {'id': 'cat_housing', 'name': 'Vivienda', 'icon': 'home', 'color': '#8B5CF6', 'keywords': '["alquiler","hipoteca","comunidad","seguro hogar"]'},
      {'id': 'cat_services', 'name': 'Servicios', 'icon': 'electrical_services', 'color': '#06B6D4', 'keywords': '["luz","agua","gas","internet","telefono","movil"]'},
      {'id': 'cat_health', 'name': 'Salud', 'icon': 'favorite', 'color': '#EC4899', 'keywords': '["farmacia","medico","dentista","seguro medico"]'},
      {'id': 'cat_leisure', 'name': 'Ocio', 'icon': 'sports_esports', 'color': '#10B981', 'keywords': '["cine","restaurante","bar","spotify","netflix","hbo"]'},
      {'id': 'cat_shopping', 'name': 'Compras', 'icon': 'shopping_bag', 'color': '#F97316', 'keywords': '["amazon","zara","ropa","electronica"]'},
      {'id': 'cat_education', 'name': 'Educación', 'icon': 'school', 'color': '#6366F1', 'keywords': '["curso","libro","formacion","academia"]'},
      {'id': 'cat_subscriptions', 'name': 'Suscripciones', 'icon': 'subscriptions', 'color': '#E879F9', 'keywords': '["netflix","spotify","hbo","disney","youtube"]'},
      {'id': 'cat_other_expense', 'name': 'Otros gastos', 'icon': 'more_horiz', 'color': '#64748B', 'keywords': '[]'},
    ];

    for (final cat in expenseCategories) {
      await db.insert('categories', {
        ...cat,
        'parent_id': null,
        'type': 'expense',
        'sort_order': expenseCategories.indexOf(cat),
        'is_system': 1,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
    }

    // Default income categories
    final incomeCategories = [
      {'id': 'cat_salary', 'name': 'Salario', 'icon': 'work', 'color': '#10B981', 'keywords': '["nomina","salario","sueldo"]'},
      {'id': 'cat_freelance', 'name': 'Freelance', 'icon': 'laptop', 'color': '#00F0FF', 'keywords': '["freelance","proyecto","factura"]'},
      {'id': 'cat_investments_income', 'name': 'Inversiones', 'icon': 'trending_up', 'color': '#A855F7', 'keywords': '["dividendo","interes","rendimiento"]'},
      {'id': 'cat_other_income', 'name': 'Otros ingresos', 'icon': 'more_horiz', 'color': '#64748B', 'keywords': '[]'},
    ];

    for (final cat in incomeCategories) {
      await db.insert('categories', {
        ...cat,
        'parent_id': null,
        'type': 'income',
        'sort_order': incomeCategories.indexOf(cat),
        'is_system': 1,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
    }

    // Default settings
    final defaultSettings = {
      'currency': 'EUR',
      'date_format': 'dd/MM/yyyy',
      'language': 'es',
      'neon_intensity': '0.7',
      'theme': 'dark',
      'start_screen': 'dashboard',
      'hide_amounts': 'false',
      'auto_lock': 'false',
      'auto_lock_timeout': '60',
      'pin_enabled': 'false',
      'biometrics_enabled': 'false',
      'first_launch': 'true',
    };

    for (final entry in defaultSettings.entries) {
      await db.insert('settings', {
        'key': entry.key,
        'value': entry.value,
        'type': 'string',
        'updated_at': now,
      });
    }
  }

  /// Close database
  Future<void> close() async {
    final db = await database;
    db.close();
    _database = null;
  }
}
