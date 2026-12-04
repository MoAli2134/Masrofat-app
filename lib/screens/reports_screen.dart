// شاشة التقارير: ملخص شهري حسب الفئة
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_toggle.dart';
import '../models/models.dart';
import '../services/database_helper.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _monthKey = currentMonthKey();
  Map<String, double> _totals = {};
  double _total = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final totals = await DatabaseHelper.instance.getCategoryTotalsForMonth(_monthKey);
    final total = await DatabaseHelper.instance.getTotalForMonth(_monthKey);
    if (!mounted) return;
    setState(() {
      _totals = totals;
      _total = total;
      _loading = false;
    });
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

  @override
  Widget build(BuildContext context) {
    final parts = _monthKey.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final sorted = _totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    // In RTL the "previous month" arrow points right; in LTR it points left.
    final prevIcon = AppStrings.isArabic ? Icons.arrow_forward : Icons.arrow_back;
    final nextIcon = AppStrings.isArabic ? Icons.arrow_back : Icons.arrow_forward;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('monthlyReports')),
        actions: const [LanguageToggleButton()],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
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
                Card(
                  color: Colors.blue.withOpacity(0.12),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Text(AppStrings.t('monthTotal')),
                        const SizedBox(height: 6),
                        Text(formatPounds(_total), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.blue)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (sorted.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(AppStrings.t('noExpensesMonth'), textAlign: TextAlign.center),
                    ),
                  )
                else
                  ...sorted.map((e) {
                    final percent = _total > 0 ? (e.value / _total) : 0.0;
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(AppStrings.categoryDisplay(e.key),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ),
                                Text('${formatPounds(e.value)} • ${(percent * 100).toStringAsFixed(0)}%'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: percent.clamp(0.0, 1.0),
                              color: Color(categoryColors[e.key] ?? 0xFF9E9E9E),
                              minHeight: 9,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
