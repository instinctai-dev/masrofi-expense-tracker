import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

const int kDbVersion = 1;
const String kDbName = 'masrofi.db';

const List<Map<String, Object>> kDefaultExpenseCategories = [
  {'name': 'الطعام', 'icon': 'restaurant', 'color': 0xFFF59E0B, 'pct': 30.0},
  {'name': 'المواصلات', 'icon': 'car', 'color': 0xFF3B82F6, 'pct': 20.0},
  {'name': 'المشتريات', 'icon': 'bag', 'color': 0xFF8B5CF6, 'pct': 25.0},
  {'name': 'الترفيه', 'icon': 'game', 'color': 0xFFEC4899, 'pct': 12.0},
  {'name': 'الفواتير', 'icon': 'bill', 'color': 0xFF14B8A6, 'pct': 0.0},
  {'name': 'أخرى', 'icon': 'more', 'color': 0xFF9CA3AF, 'pct': 13.0},
];

const List<Map<String, Object>> kDefaultIncomeCategories = [
  {'name': 'راتب', 'icon': 'work', 'color': 0xFF10B981},
  {'name': 'مكافأة', 'icon': 'gift', 'color': 0xFFF59E0B},
  {'name': 'عمل حر', 'icon': 'laptop', 'color': 0xFF3B82F6},
  {'name': 'استثمار', 'icon': 'trend', 'color': 0xFF8B5CF6},
  {'name': 'أخرى', 'icon': 'more', 'color': 0xFF9CA3AF},
];

Future<void> _onConfigure(Database db) async {
  await db.execute('PRAGMA foreign_keys = ON');
}

Future<void> _onCreate(Database db, int version) async {
  final batch = db.batch();
  batch.execute('''
    CREATE TABLE categories(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      type TEXT NOT NULL CHECK(type IN ('expense','income')),
      icon TEXT NOT NULL,
      color INTEGER NOT NULL,
      budget_percent REAL NOT NULL DEFAULT 0 CHECK(budget_percent >= 0 AND budget_percent <= 100),
      sort INTEGER NOT NULL DEFAULT 0,
      UNIQUE(name, type)
    )''');
  batch.execute('''
    CREATE TABLE transactions(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      type TEXT NOT NULL CHECK(type IN ('expense','income')),
      amount INTEGER NOT NULL CHECK(amount > 0),
      category_id INTEGER NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
      date TEXT NOT NULL,
      payment_method TEXT NOT NULL DEFAULT '',
      note TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    )''');
  batch.execute('CREATE INDEX idx_tx_date ON transactions(date)');
  batch.execute('CREATE INDEX idx_tx_cat ON transactions(category_id)');
  batch.execute('CREATE INDEX idx_tx_type_date ON transactions(type, date)');
  batch.execute('''
    CREATE TABLE budgets(
      month TEXT PRIMARY KEY,
      amount INTEGER NOT NULL CHECK(amount >= 0)
    )''');
  batch.execute('''
    CREATE TABLE goals(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      target INTEGER NOT NULL CHECK(target > 0),
      saved INTEGER NOT NULL DEFAULT 0 CHECK(saved >= 0),
      deadline TEXT,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    )''');
  batch.execute('''
    CREATE TABLE settings(
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )''');
  var i = 0;
  for (final c in kDefaultExpenseCategories) {
    batch.insert('categories', {
      'name': c['name'],
      'type': 'expense',
      'icon': c['icon'],
      'color': c['color'],
      'budget_percent': c['pct'],
      'sort': i++,
    });
  }
  i = 0;
  for (final c in kDefaultIncomeCategories) {
    batch.insert('categories', {
      'name': c['name'],
      'type': 'income',
      'icon': c['icon'],
      'color': c['color'],
      'budget_percent': 0,
      'sort': i++,
    });
  }
  await batch.commit(noResult: true);
}

Future<Database> openAppDatabase({String? path, DatabaseFactory? factory}) async {
  final f = factory ?? databaseFactory;
  final dbPath = path ?? p.join(await f.getDatabasesPath(), kDbName);
  return f.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: kDbVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    ),
  );
}
