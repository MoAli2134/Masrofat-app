// شاشة الميزانية الشهرية: إجمالية ولكل فئة
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_toggle.dart';
import '../models/models.dart';
import '../services/database_helper.dart';
import '../services/refresh_service.dart';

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
    RefreshService.instance.tick.addListener(_onRefreshTick);
    _loadData();
  }

  /// Reload when the tab becomes active again (spending may have changed
  /// on another tab). Typed budget values are preserved: _controllerFor
  /// only fills a field that is still empty.
  void _onRefreshTick() => _loadData();

  @override
  void dispose() {
    RefreshService.instance.tick.removeListener(_onRefreshTick);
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
      c.text = _formatBudgetAmount(value);
    }
    return c;
  }

  /// Budget amount with up to 2 decimals, trailing zeros stripped
  /// (99.50 -> "99.5", 100 -> "100") so the field never shows a value
  /// rounded up from the one actually saved.
  static String _formatBudgetAmount(double value) {
    var text = value.toStringAsFixed(2);
    if (text.contains('.')) {
      text = text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    }
    return text;
  }

  Future<void> _saveBudget(String category, String text) async {
    final amount = double.tryParse(text.trim());
    if (amount == null || amount <= 0) {
      if (text.trim().isEmpty) {
        await DatabaseHelper.instance.deleteBudget(category);
        _loadData();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.t('enterValidAmount'))),
        );
      }
      return;
    }
    await DatabaseHelper.instance.setBudget(category, amount);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.t('budgetSaved'))),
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
                      ? AppStrings.spentLabel(formatPounds(spentAmount))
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
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(AppStrings.t('budgetExceeded'), style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: AppStrings.t('monthlyBudgetField'),
                      prefixText: '£ ',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _saveBudget(category, controller.text),
                  child: Text(AppStrings.t('save')),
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
      appBar: AppBar(
        title: Text(AppStrings.t('monthlyBudget')),
        actions: const [LanguageToggleButton()],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  AppStrings.t('budgetIntro'),
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12),
                _budgetRow(AppStrings.t('totalBudgetLabel'), '__total__', _monthTotal),
                const SizedBox(height: 8),
                Text(AppStrings.t('budgetPerCategory'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                ...expenseCategories.map(
                  (cat) => _budgetRow(AppStrings.categoryDisplay(cat), cat, _spent[cat] ?? 0),
                ),
              ],
            ),
    );
  }
}
