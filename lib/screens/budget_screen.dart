// شاشة الميزانية الشهرية: إجمالية ولكل فئة
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/database_helper.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  Map<String, double> _spent = {};
  double _monthTotal = 0;
  double? _totalBudget;
  final Map<String, double?> _categoryBudgets = {};
  final Map<String, TextEditingController> _controllers = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    final monthKey = currentMonthKey();
    final spent = await DatabaseHelper.instance.getCategoryTotalsForMonth(monthKey);
    final total = await DatabaseHelper.instance.getTotalForMonth(monthKey);
    final totalBudget = await DatabaseHelper.instance.getBudget('__total__');
    final budgets = <String, double?>{};
    for (final cat in expenseCategories) {
      budgets[cat] = await DatabaseHelper.instance.getBudget(cat);
    }
    if (!mounted) return;
    setState(() {
      _spent = spent;
      _monthTotal = total;
      _totalBudget = totalBudget;
      _categoryBudgets.clear();
      _categoryBudgets.addAll(budgets);
      _loading = false;
    });
  }

  TextEditingController _controllerFor(String key, double? value) {
    _controllers.putIfAbsent(key, () => TextEditingController());
    final c = _controllers[key]!;
    if (c.text.isEmpty && value != null) {
      c.text = value.toStringAsFixed(0);
    }
    return c;
  }

  Future<void> _saveBudget(String category, String text) async {
    final amount = double.tryParse(text.trim());
    if (amount == null || amount <= 0) {
      if (text.trim().isEmpty) {
        await DatabaseHelper.instance.deleteBudget(category);
        _loadData();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اكتب مبلغاً صحيحاً أكبر من صفر')),
        );
      }
      return;
    }
    await DatabaseHelper.instance.setBudget(category, amount);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ الميزانية')),
    );
    _loadData();
  }

  Widget _budgetRow(String label, String category, double spentAmount) {
    final budget = category == '__total__' ? _totalBudget : _categoryBudgets[category];
    final controller = _controllerFor(category, budget);
    final ratio = (budget != null && budget > 0) ? (spentAmount / budget) : 0.0;
    final exceeded = budget != null && spentAmount > budget;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                Text(
                  budget == null
                      ? 'المصروف: ${formatPounds(spentAmount)}'
                      : '${formatPounds(spentAmount)} / ${formatPounds(budget)}',
                  style: TextStyle(color: exceeded ? Colors.red : null, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (budget != null)
              LinearProgressIndicator(
                value: ratio.clamp(0.0, 1.0),
                color: exceeded ? Colors.red : (ratio > 0.8 ? Colors.orange : Colors.green),
                minHeight: 9,
              ),
            if (exceeded)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('تنبيه: تجاوزت هذه الميزانية!', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'الميزانية الشهرية (£)',
                      prefixText: '£ ',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _saveBudget(category, controller.text),
                  child: const Text('حفظ'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الميزانية الشهرية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'حدّد ميزانية لكل شهر، وسيظهر لك التقدم والتنبيه عند التجاوز.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12),
                _budgetRow('الميزانية الإجمالية للشهر', '__total__', _monthTotal),
                const SizedBox(height: 8),
                const Text('ميزانية كل فئة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                ...expenseCategories.map(
                  (cat) => _budgetRow(cat, cat, _spent[cat] ?? 0),
                ),
              ],
            ),
    );
  }
}
