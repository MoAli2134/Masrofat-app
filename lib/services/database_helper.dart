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
    return await openDatabase(path,
        version: 5, onCreate: _onCreate, onUpgrade: _onUpgrade);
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
    if (oldVersion < 3) {
      // جداول الإضافات المخصصة (أقسام وعناصر مستلزمات + أنواع فواتير)
      await db.execute('''
        CREATE TABLE IF NOT EXISTS custom_supply_sections(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          key TEXT NOT NULL UNIQUE,
          name_ar TEXT NOT NULL DEFAULT '',
          name_en TEXT NOT NULL DEFAULT ''
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS custom_supply_items(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          section_key TEXT NOT NULL,
          name_ar TEXT NOT NULL DEFAULT '',
          name_en TEXT NOT NULL DEFAULT ''
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS custom_bill_types(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          key TEXT NOT NULL UNIQUE,
          name_ar TEXT NOT NULL DEFAULT '',
          name_en TEXT NOT NULL DEFAULT ''
        )
      ''');
      // نوع الفاتورة: عمود جديد، القيم القديمة تصبح 'other'
      final billColumns = await db.rawQuery('PRAGMA table_info(bills)');
      final hasType = billColumns.any((c) => c['name'] == 'type');
      if (!hasType) {
        await db.execute(
            "ALTER TABLE bills ADD COLUMN type TEXT NOT NULL DEFAULT 'other'");
      }
      // ترحيل فئات المستلزمات القديمة إلى مفاتيح الأقسام الجديدة
      await db.update('supplies', {'category': 'cleaning'},
          where: 'category = ?', whereArgs: ['تنظيف']);
      await db.update('supplies', {'category': 'other'},
          where: 'category = ?', whereArgs: ['أكل']);
      await db.update('supplies', {'category': 'other'},
          where: 'category = ?', whereArgs: ['أخرى']);
    }
    if (oldVersion < 4) {
      // تجاوزات إعادة تسمية العناصر الجاهزة (أقسام وعناصر ونوع فاتورة)
      await db.execute('''
        CREATE TABLE IF NOT EXISTS name_overrides(
          kind TEXT NOT NULL,
          key TEXT NOT NULL,
          name_ar TEXT NOT NULL DEFAULT '',
          name_en TEXT NOT NULL DEFAULT '',
          PRIMARY KEY (kind, key)
        )
      ''');
    }
    if (oldVersion < 5) {
      // بصمات معاملات كشوف الحساب المستوردة لمنع التكرار الواعي
      // بالعدد: كل استيراد يضيف صفاً لكل نسخة مستوردة، فمعاملتان
      // متطابقتان في اليوم نفسه (باص ذهاباً وإياباً) لهما صفان،
      // وإعادة استيراد الكشف نفسه لا تضيف شيئاً. المصروفات
      // المدخلة يدوياً بلا بصمة ولا تؤثر في العدّ.
      await _createImportedTransactionsTable(db);
    }
  }

  Future<void> _createImportedTransactionsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS imported_transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fingerprint TEXT NOT NULL,
        source TEXT NOT NULL,
        expense_id INTEGER,
        imported_at TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_imported_fingerprint '
      'ON imported_transactions(fingerprint)',
    );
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
        paidMonth TEXT NOT NULL DEFAULT '',
        type TEXT NOT NULL DEFAULT 'other'
      )
    ''');
    await db.execute('''
      CREATE TABLE supplies(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        category TEXT NOT NULL DEFAULT 'other',
        estimatedPrice REAL NOT NULL DEFAULT 0,
        isPurchased INTEGER NOT NULL DEFAULT 0
      )
    ''');
    // ---------- الأقسام والعناصر وأنواع الفواتير المخصصة ----------
    await db.execute('''
      CREATE TABLE custom_supply_sections(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        key TEXT NOT NULL UNIQUE,
        name_ar TEXT NOT NULL DEFAULT '',
        name_en TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE custom_supply_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        section_key TEXT NOT NULL,
        name_ar TEXT NOT NULL DEFAULT '',
        name_en TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE custom_bill_types(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        key TEXT NOT NULL UNIQUE,
        name_ar TEXT NOT NULL DEFAULT '',
        name_en TEXT NOT NULL DEFAULT ''
      )
    ''');
    // ---------- تجاوزات إعادة تسمية العناصر الجاهزة ----------
    await db.execute('''
      CREATE TABLE name_overrides(
        kind TEXT NOT NULL,
        key TEXT NOT NULL,
        name_ar TEXT NOT NULL DEFAULT '',
        name_en TEXT NOT NULL DEFAULT '',
        PRIMARY KEY (kind, key)
      )
    ''');
    // ---------- بصمات معاملات كشوف الحساب المستوردة ----------
    await _createImportedTransactionsTable(db);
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
    // حذف مصروف مستورد يحرّر بصمته، فيمكن إعادة استيراده لاحقاً
    // بدل أن يبقى محجوباً كبصمة بلا مصروف.
    await db.delete('imported_transactions',
        where: 'expense_id = ?', whereArgs: [id]);
    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- استيراد كشوف الحساب ----------

  /// عدد نسخ كل بصمة مستوردة سابقاً (من كل المصادر، حتى يعمل
  /// منع التكرار لو استُوردت الفترة نفسها PDF ثم CSV).
  /// المصروفات اليدوية بلا بصمة فلا تظهر هنا.
  Future<Map<String, int>> getImportedFingerprintCounts() async {
    final db = await database;
    final maps = await db.query(
      'imported_transactions',
      columns: ['fingerprint'],
    );
    final counts = <String, int>{};
    for (final map in maps) {
      final fingerprint = map['fingerprint'] as String;
      counts[fingerprint] = (counts[fingerprint] ?? 0) + 1;
    }
    return counts;
  }

  /// حفظ معاملات مستوردة دفعة واحدة مع بصماتها، في معاملة
  /// قاعدة بيانات واحدة: إما تُحفظ كلها أو لا شيء.
  /// يعيد عدد المصروفات المحفوظة.
  Future<int> importExpensesWithFingerprints(
    List<({Expense expense, String fingerprint, String source})> items,
  ) async {
    if (items.isEmpty) return 0;
    final db = await database;
    final importedAt = DateTime.now().toIso8601String();
    var count = 0;
    await db.transaction((txn) async {
      for (final item in items) {
        final expenseId = await txn.insert('expenses', item.expense.toMap());
        await txn.insert('imported_transactions', {
          'fingerprint': item.fingerprint,
          'source': item.source,
          'expense_id': expenseId,
          'imported_at': importedAt,
        });
        count++;
      }
    });
    return count;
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
    final maps =
        await db.query('supplies', orderBy: 'isPurchased ASC, id DESC');
    return maps.map((m) => SupplyItem.fromMap(m)).toList();
  }

  Future<int> deletePurchasedSupplies() async {
    final db = await database;
    return await db
        .delete('supplies', where: 'isPurchased = ?', whereArgs: [1]);
  }

  // ---------- الأقسام المخصصة للمستلزمات ----------

  Future<int> insertCustomSupplySection(CustomSupplySection section) async {
    final db = await database;
    return await db.insert('custom_supply_sections', section.toMap());
  }

  Future<List<CustomSupplySection>> getAllCustomSupplySections() async {
    final db = await database;
    final maps = await db.query('custom_supply_sections', orderBy: 'id ASC');
    return maps.map((m) => CustomSupplySection.fromMap(m)).toList();
  }

  Future<int> deleteCustomSupplySection(String key) async {
    final db = await database;
    // Supply items in the deleted section move to 'other' so they
    // stay visible instead of pointing at a section that no longer
    // exists.
    await db.update('supplies', {'category': 'other'},
        where: 'category = ?', whereArgs: [key]);
    await db.delete('custom_supply_items',
        where: 'section_key = ?', whereArgs: [key]);
    return await db
        .delete('custom_supply_sections', where: 'key = ?', whereArgs: [key]);
  }

  // ---------- العناصر المخصصة للمستلزمات ----------

  Future<int> insertCustomSupplyItem(CustomSupplyItem item) async {
    final db = await database;
    return await db.insert('custom_supply_items', item.toMap());
  }

  Future<List<CustomSupplyItem>> getAllCustomSupplyItems() async {
    final db = await database;
    final maps = await db.query('custom_supply_items', orderBy: 'id ASC');
    return maps.map((m) => CustomSupplyItem.fromMap(m)).toList();
  }

  Future<int> deleteCustomSupplyItem(int id) async {
    final db = await database;
    return await db
        .delete('custom_supply_items', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- أنواع الفواتير المخصصة ----------

  Future<int> insertCustomBillType(CustomBillType type) async {
    final db = await database;
    return await db.insert('custom_bill_types', type.toMap());
  }

  Future<List<CustomBillType>> getAllCustomBillTypes() async {
    final db = await database;
    final maps = await db.query('custom_bill_types', orderBy: 'id ASC');
    return maps.map((m) => CustomBillType.fromMap(m)).toList();
  }

  Future<int> deleteCustomBillType(String key) async {
    final db = await database;
    // Bills using the deleted type fall back to 'other' so none is
    // left pointing at a type that no longer exists.
    await db.update('bills', {'type': 'other'},
        where: 'type = ?', whereArgs: [key]);
    return await db
        .delete('custom_bill_types', where: 'key = ?', whereArgs: [key]);
  }

  // ---------- إعادة تسمية الأقسام والعناصر وأنواع الفواتير ----------

  Future<int> updateCustomSupplySection(CustomSupplySection section) async {
    final db = await database;
    return await db.update(
      'custom_supply_sections',
      section.toMap(),
      where: 'id = ?',
      whereArgs: [section.id],
    );
  }

  Future<int> updateCustomSupplyItem(CustomSupplyItem item) async {
    final db = await database;
    return await db.update(
      'custom_supply_items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> updateCustomBillType(CustomBillType type) async {
    final db = await database;
    return await db.update(
      'custom_bill_types',
      type.toMap(),
      where: 'id = ?',
      whereArgs: [type.id],
    );
  }

  /// تجاوزات إعادة تسمية العناصر الجاهزة: تُحفظ باسم المفتاح الأصلي
  /// فيبقى ارتباط العناصر والفواتير الحالية بالمفتاح كما هو.
  Future<List<NameOverride>> getNameOverrides() async {
    final db = await database;
    final maps = await db.query('name_overrides', orderBy: 'kind ASC, key ASC');
    return maps.map((m) => NameOverride.fromMap(m)).toList();
  }

  Future<void> setNameOverride(NameOverride override) async {
    final db = await database;
    await db.insert(
      'name_overrides',
      override.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> deleteNameOverride(String kind, String key) async {
    final db = await database;
    return await db.delete('name_overrides',
        where: 'kind = ? AND key = ?', whereArgs: [kind, key]);
  }
}
