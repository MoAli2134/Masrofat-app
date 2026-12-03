// شاشة قائمة المصروفات مع فلترة حسب الشهر والفئة والبحث
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/database_helper.dart';
import 'add_expense_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  List<Expense> _all = [];
  String _monthKey = currentMonthKey();
  String _categoryFilter = 'الكل';
  String _search = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final list = await DatabaseHelper.instance.getExpensesForMonth(_monthKey);
    if (!mounted) return;
    setState(() {
      _all = list;
      _loading = false;
    });
  }

  List<Expense> get _filtered {
    return _all.where((e) {
      if (_categoryFilter != 'الكل' && e.category != _categoryFilter) return false;
      if (_search.isNotEmpty &&
          !e.note.toLowerCase().contains(_search.toLowerCase()) &&
          !e.category.contains(_search)) {
        return false;
      }
      return true;
    }).toList();
  }

  double get _filteredTotal {
    double total = 0;
    for (final e in _filtered) {
      total += e.amount;
    }
    return total;
  }

  void _changeMonth(int offset) {
    final parts = _monthKey.split('-');
    final current = DateTime(int.parse(parts[0]), int.parse(parts[1]));
    final next = DateTime(current.year, current.month + offset);
    setState(() {
      _monthKey = '${next.year}-${next.month.toString().padLeft(2, '0')}';
      _loading = true;
    });
    _loadData();
  }

  Future<void> _confirmDelete(Expense e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف المصروف'),
        content: Text('هل تريد حذف هذا المصروف (${formatPounds(e.amount)})؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseHelper.instance.deleteExpense(e.id!);
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final parts = _monthKey.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    return Scaffold(
      appBar: AppBar(title: const Text('المصروفات')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => _changeMonth(-1)),
                Text(monthNameArabic(year, month), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => _changeMonth(1)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'بحث في الملاحظات',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: ['الكل', ...expenseCategories].map((c) {
                final selected = _categoryFilter == c;
                return Padding(
                  padding: const EdgeInsets.only(left: 6
