// الشاشة الرئيسية: لوحة التحكم
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_toggle.dart';
import '../models/models.dart';
import '../services/database_helper.dart';
import '../services/refresh_service.dart';
import 'add_expense_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double _monthTotal = 0;
  double _todayTotal = 0;
  double? _totalBudget;
  Map<String, double> _categoryTotals = {};
  List<Expense> _recent = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    RefreshService.instance.tick.addListener(_onRefreshTick);
    _loadData();
  }

  /// Reload when the tab becomes active again (data may have changed
  /// on another tab). Scroll position is preserved.
  void _onRefreshTick() => _loadData();

  @override
  void dispose() {
    RefreshService.instance.tick.removeListener(_onRefreshTick);
    super.dispose();
  }

  Future<void> _loadData() async {
    final monthKey = currentMonthKey();
    final monthTotal = await DatabaseHelper.instance.getTotalForMonth(monthKey);
    final todayTotal = await DatabaseHelper.instance.getTotalForDay(DateTime.now());
    final totals = await DatabaseHelper.instance.getCategoryTotalsForMonth(monthKey);
    final all = await DatabaseHelper.instance.getExpensesForMonth(monthKey);
    final budget = await DatabaseHelper.instance.getBudget('__total__');
    if (!mounted) return;
    setState(() {
      _monthTotal = monthTotal;
      _todayTotal = todayTotal;
      _categoryTotals = totals;
      _recent = all.take(5).toList();
      _totalBudget = budget;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('appTitle')),
        actions: [
          const LanguageToggleButton(),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: AppStrings.t('settings'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SettingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: AppStrings.t('reports'),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ReportsScreen()),
              );
              _loadData();
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: AppStrings.t('refresh'),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    AppStrings.monthName(now.year, now.month),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(AppStrings.t('monthSpent'), formatPounds(_monthTotal), Colors.blue),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _summaryCard(AppStrings.t('todaySpent'), formatPounds(_todayTotal), Colors.green),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_totalBudget != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(AppStrings.t('monthBudget'),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ),
                                Flexible(
                                  child: Text(
                                      '${formatPounds(_monthTotal)} / ${formatPounds(_totalBudget!)}',
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: _totalBudget! > 0
                                  ? (_monthTotal / _totalBudget!).clamp(0.0, 1.0)
                                  : 0,
                              color: _monthTotal > _totalBudget! ? Colors.red : Colors.blue,
                              minHeight: 10,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _monthTotal > _totalBudget!
                                  ? AppStrings.overBudgetBy(formatPounds(_monthTotal - _totalBudget!))
                                  : AppStrings.budgetRemaining(formatPounds(_totalBudget! - _monthTotal)),
                              style: TextStyle(
                                color: _monthTotal > _totalBudget! ? Colors.red : Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(AppStrings.t('expensesByCategory'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_categoryTotals.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          AppStrings.t('noExpensesThisMonth'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            SizedBox(
                              height: 200,
                              child: PieChart(
                                PieChartData(
                                  sectionsSpace: 2,
                                  centerSpaceRadius: 40,
                                  sections: _categoryTotals.entries.map((e) {
                                    final color = Color(categoryColors[e.key] ?? 0xFF9E9E9E);
                                    final percent = _monthTotal > 0 ? (e.value / _monthTotal * 100) : 0;
                                    return PieChartSectionData(
                                      value: e.value,
                                      title: '${percent.toStringAsFixed(0)}%',
                                      color: color,
                                      radius: 55,
                                      titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            ..._categoryTotals.entries.map((e) {
                              final color = Color(categoryColors[e.key] ?? 0xFF9E9E9E);
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  children: [
                                    Container(width: 14, height: 14, color: color),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(AppStrings.categoryDisplay(e.key))),
                                    Text(formatPounds(e.value), style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(AppStrings.t('recentExpenses'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_recent.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(AppStrings.t('noExpensesYet'), textAlign: TextAlign.center),
                      ),
                    )
                  else
                    ..._recent.map((e) => Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Color(categoryColors[e.category] ?? 0xFF9E9E9E),
                              child: Text(AppStrings.categoryDisplay(e.category).substring(0, 1), style: const TextStyle(color: Colors.white)),
                            ),
                            title: Text(e.note.isEmpty ? AppStrings.categoryDisplay(e.category) : e.note),
                            subtitle: Text('${AppStrings.categoryDisplay(e.category)} • ${e.date.day}/${e.date.month}/${e.date.year} • ${AppStrings.paymentDisplay(e.paymentMethod)}'),
                            trailing: Text(formatPounds(e.amount), style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        )),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fabHome',
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddExpenseScreen()),
          );
          // AddExpenseScreen pops the saved expense's month key.
          if (result != null) _loadData();
        },
        tooltip: AppStrings.t('addExpense'),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _summaryCard(String label, String value, Color color) {
    return Card(
      color: color.withOpacity(0.12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
