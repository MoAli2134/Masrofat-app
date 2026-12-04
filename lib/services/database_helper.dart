// قاعدة البيانات المحلية (sqflite) - تعمل بدون إنترنت
// الجداول: expenses, budgets, bills, supplies
// لا توجد أي بيانات تجريبية: التطبيق يبدأ فارغاً

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/models.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'masrofat.db');
    return await openDatabase(path, version: 2, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS settings(
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE expenses(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        paymentMethod TEXT NOT NULL DEFAULT 'كاش'
      )
    ''');
    await db.execute('''
      CREATE TABLE budgets(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL UNIQUE,
        amount REAL NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE bills(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        dueDay INTEGER NOT NULL,
        isPaid INTEGER NOT NULL DEFAULT 0,
        paidMonth TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE supplies(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        category TEXT NOT NULL DEFAULT 'أكل',
        estimatedPrice REAL NOT NULL DEFAULT 0,
        isPurchased INTEGER NOT NULL DEFAULT 0
      )
    ''');
    // ---------- الإعدادات (مثل اللغة المحفوظة) ----------
    await db.execute('''
      CREATE TABLE settings(
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // ---------- الإعدادات ----------

  Future<String?> getSetting(String key) async {
    final db = await database;
    final maps = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return maps.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- المصروفات ----------

  Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return await db.insert('expenses', expense.toMap());
  }

  Future<int> updateExpense(Expense expense) async {
    final db = await database;
    return await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final maps = await db.query('expenses', orderBy: 'date DESC, id DESC');
    return maps.map((m) => Expense.fromMap(m)).toList();
  }

  /// مصروفات شهر معين: monthKey بصيغة yyyy-MM
  Future<List<Expense>> getExpensesForMonth(String monthKey) async {
    final db = await database;
    final maps = await db.query(
      'expenses',
      where: "substr(date, 1, 7) = ?",
      whereArgs: [monthKey],
      orderBy: 'date DESC, id DESC',
    );
    return maps.map((m) => Expense.fromMap(m)).toList();
  }

  Future<double> getTotalForMonth(String monthKey) async {
    final list = await getExpensesForMonth(monthKey);
    double total = 0;
    for (final e in list) {
      total += e.amount;
    }
    return total;
  }

  Future<double> getTotalForDay(DateTime day) async {
    final db = await database;
    final key = day.toIso8601String().substring(0, 10);
    final maps = await db.query(
      'expenses',
      where: 'date = ?',
      whereArgs: [key],
    );
    double total = 0;
    for (final m in maps) {
      total += (m['amount'] as num).toDouble();
    }
    return total;
  }

  /// إجمالي كل فئة في شهر معين
  Future<Map<String, double>> getCategoryTotalsForMonth(String monthKey) async {
    final list = await getExpensesForMonth(monthKey);
    final totals = <String, double>{};
    for (final e in list) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    return totals;
  }

  // ---------- الميزانيات ----------

  Future<double?> getBudget(String category) async {
    final db = await database;
    final maps = await db.query(
      'budgets',
      where: 'category = ?',
      whereArgs: [category],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return (maps.first['amount'] as num).toDouble();
  }

  Future<void> setBudget(String category, double amount) async {
    final db = await database;
    await db.insert(
      'budgets',
      {'category': category, 'amount': amount},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget(String category) async {
    final db = await database;
    await db.delete('budgets', where: 'category = ?', whereArgs: [category]);
  }

  // ---------- الفواتير المتكررة ----------

  Future<int> insertBill(Bill bill) async {
    final db = await database;
    return await db.insert('bills', bill.toMap());
  }

  Future<int> updateBill(Bill bill) async {
    final db = await database;
    return await db.update(
      'bills',
      bill.toMap(),
      where: 'id = ?',
      whereArgs: [bill.id],
    );
  }

  Future<int> deleteBill(int id) async {
    final db = await database;
    return await db.delete('bills', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Bill>> getAllBills() async {
    final db = await database;
    final maps = await db.query('bills', orderBy: 'dueDay ASC');
    return maps.map((m) => Bill.fromMap(m)).toList();
  }

  // ---------- مستلزمات البيت ----------

  Future<int> insertSupply(SupplyItem item) async {
    final db = await database;
    return await db.insert('supplies', item.toMap());
  }

  Future<int> updateSupply(SupplyItem item) async {
    final db = await database;
    return await db.update(
      'supplies',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteSupply(int id) async {
    final db = await database;
    return await db.delete('supplies', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SupplyItem>> getAllSupplies() async {
    final db = await database;
    final maps = await db.query('supplies', orderBy: 'isPurchased ASC, id DESC');
    return maps.map((m) => SupplyItem.fromMap(m)).toList();
  }

  Future<int> deletePurchasedSupplies() async {
    final db = await database;
    return await db.delete('supplies', where: 'isPurchased = ?', whereArgs: [1]);
  }
}
