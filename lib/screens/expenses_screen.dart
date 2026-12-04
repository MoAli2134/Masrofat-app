// شاشة قائمة المصروفات مع فلترة حسب الشهر والفئة والبحث
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_toggle.dart';
import '../models/models.dart';
import '../services/database_helper.dart';
import '../services/refresh_service.dart';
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
    RefreshService.instance.tick.addListener(_onRefreshTick);
    _loadData();
  }

  /// Reload when the tab becomes active again (data may have changed
  /// on another tab). Month, filter and search text are preserved.
  void _onRefreshTick() => _loadData();

  @override
  void dispose() {
    RefreshService.instance.tick.removeListener(_onRefreshTick);
    super.dispose();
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
          !AppStrings.categoryDisplay(e.category)
              .toLowerCase()
              .contains(_search.toLowerCase())) {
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

  /// Handles the value popped from AddExpenseScreen: the saved expense's
  /// month key (yyyy-MM). The list jumps to that month so an expense
  /// dated in another month never "disappears"; if it is a different
  /// month from the one shown, a SnackBar names the month it went to.
  void _handleSaveResult(Object? result) {
    if (result is String) {
      final changed = result != _monthKey;
      if (changed) {
        final parts = result.split('-');
        final year = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        setState(() => _monthKey = result);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.t('savedInMonth',
                  {'month': AppStrings.monthName(year, month)})),
            ),
          );
        }
      } else {
        _loadData();
      }
    } else if (result == true) {
      _loadData();
    }
  }

  Future<void> _confirmDelete(Expense e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(AppStrings.t('deleteExpense')),
        content: Text(AppStrings.confirmDeleteExpense(formatPounds(e.amount))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(AppStrings.t('cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppStrings.t('delete'), style: const TextStyle(color: Colors.red)),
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
    // In RTL the "previous month" arrow points right; in LTR it points left.
    final prevIcon = AppStrings.isArabic ? Icons.arrow_forward : Icons.arrow_back;
    final nextIcon = AppStrings.isArabic ? Icons.arrow_back : Icons.arrow_forward;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('expenses')),
        actions: const [LanguageToggleButton()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: Icon(prevIcon), onPressed: () => _changeMonth(-1)),
                Flexible(
                  child: Text(AppStrings.monthName(year, month),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                ),
                IconButton(icon: Icon(nextIcon), onPressed: () => _changeMonth(1)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              decoration: InputDecoration(
                labelText: AppStrings.t('searchNotes'),
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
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
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(AppStrings.allDisplay(c)),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _categoryFilter = c);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(AppStrings.expenseCount(_filtered.length),
                      overflow: TextOverflow.ellipsis),
                ),
                Flexible(
                  child: Text(
                      '${AppStrings.t('total')}: ${formatPounds(_filteredTotal)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? Center(
                        child: Text(
                          AppStrings.t('noMatchingExpenses'),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final e = _filtered[i];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Color(categoryColors[e.category] ?? 0xFF9E9E9E),
                                child: Text(AppStrings.categoryDisplay(e.category).substring(0, 1), style: const TextStyle(color: Colors.white)),
                              ),
                              title: Text(e.note.isEmpty ? AppStrings.categoryDisplay(e.category) : e.note),
                              subtitle: Text('${AppStrings.categoryDisplay(e.category)} • ${e.date.day}/${e.date.month}/${e.date.year} • ${AppStrings.paymentDisplay(e.paymentMethod)}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(formatPounds(e.amount),
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    onPressed: () async {
                                      final result = await Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => AddExpenseScreen(expense: e)),
                                      );
                                      _handleSaveResult(result);
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                                    onPressed: () => _confirmDelete(e),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fabExpenses',
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddExpenseScreen()),
          );
          _handleSaveResult(result);
        },
        tooltip: AppStrings.t('addExpense'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
