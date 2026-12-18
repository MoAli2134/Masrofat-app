// الشاشة الرئيسية: لوحة التحكم
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_toggle.dart';
import '../models/models.dart';
import '../services/bank_statement_import_flow.dart';
import '../services/database_helper.dart';
import '../services/refresh_service.dart';
import '../services/voice_command_parser.dart';
import '../services/voice_input_service.dart';
import '../widgets/voice_command_confirm_dialog.dart';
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

  /// آخر نص سُمع أثناء أمر صوتي (نتائج جزئية ثم نهائية).
  String _lastHeard = '';

  /// آخر نوع خطأ سجّله الاستماع الحالي (يُقرأ أيضاً من الخدمة).
  String? _lastErrorKind;

  /// هل ننتظر انتهاء استماع لأمر صوتي بدأ من هذه الشاشة؟
  bool _awaitingCommand = false;

  @override
  void initState() {
    super.initState();
    RefreshService.instance.tick.addListener(_onRefreshTick);
    VoiceInputService.instance.listening.addListener(_onListeningChanged);
    _loadData();
  }

  /// Reload when the tab becomes active again (data may have changed
  /// on another tab). Scroll position is preserved.
  void _onRefreshTick() => _loadData();

  @override
  void dispose() {
    RefreshService.instance.tick.removeListener(_onRefreshTick);
    VoiceInputService.instance.listening.removeListener(_onListeningChanged);
    VoiceInputService.instance.cancelListening();
    super.dispose();
  }

  /// عند انتهاء استماع بدأ من هذه الشاشة: مسار واحد لكل نهاية
  /// استماع دون حفظ — تأكيد عند فهم الأمر، أو نافذة "لم أفهم"
  /// مع سبب الخطأ وزر إعادة المحاولة عند أي خطأ أو عدم سماع
  /// شيء، أو رسالة الإذن عند رفضه. لا نهاية صامتة.
  void _onListeningChanged() {
    if (VoiceInputService.instance.listening.value) return;
    if (!_awaitingCommand) return;
    _awaitingCommand = false;
    if (!mounted) return;
    final errorKind =
        VoiceInputService.instance.lastErrorKind ?? _lastErrorKind;
    if (errorKind == 'permission') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('voicePermissionDenied'))),
      );
      return;
    }
    _handleHeard(_lastHeard.trim(), errorKind: errorKind);
  }

  /// يبدأ أو يوقف الاستماع لأمر صوتي من بطاقة الأوامر الصوتية.
  Future<void> _toggleVoiceCommand() async {
    final service = VoiceInputService.instance;
    if (service.listening.value) {
      await service.stopListening();
      return;
    }
    // يُلتقط قبل أي await حتى لا يُستخدم context بعد فجوة غير متزامنة
    final messenger = ScaffoldMessenger.of(context);
    _lastHeard = '';
    _lastErrorKind = null;
    _awaitingCommand = true;
    final result = await service.startListening(
      onResult: (text) {
        _lastHeard = text;
        if (mounted) setState(() {});
      },
      onError: (kind) {
        // يُسجَّل فقط؛ العرض يتم مرة واحدة عند نهاية الاستماع
        // في _onListeningChanged حتى لا تظهر رسالتان لنفس الفشل.
        _lastErrorKind = kind;
      },
    );
    if (!mounted) return;
    if (result != VoiceStartResult.started) {
      _awaitingCommand = false;
      messenger.showSnackBar(
        SnackBar(
          content: Text(result == VoiceStartResult.permissionDenied
              ? AppStrings.t('voicePermissionDenied')
              : AppStrings.t('voiceUnavailable')),
        ),
      );
    }
  }

  /// يعالج النص المسموع: تحليل، ثم تأكيد قبل أي حفظ.
  /// عند عدم سماع شيء أو عدم فهم الأمر تُعرض نافذة "لم أفهم"
  /// مع سبب الخطأ إن وجد وزر لإعادة المحاولة — لا نهاية صامتة.
  Future<void> _handleHeard(String heard, {String? errorKind}) async {
    if (heard.isEmpty) {
      final retry = await showVoiceNotUnderstoodDialog(context,
          transcript: heard, errorKind: errorKind);
      if (retry && mounted) _toggleVoiceCommand();
      return;
    }
    final command = parseVoiceCommand(heard);
    if (command is UnknownCommand) {
      final retry = await showVoiceNotUnderstoodDialog(context,
          transcript: heard, errorKind: errorKind);
      if (retry && mounted) _toggleVoiceCommand();
      return;
    }
    final confirmed = await showVoiceCommandConfirmDialog(
      context,
      command: command,
      transcript: heard,
    );
    if (confirmed == null || !mounted) return;
    // يُلتقط قبل أي await حتى لا يُستخدم context بعد فجوة غير متزامنة
    final messenger = ScaffoldMessenger.of(context);
    if (confirmed is AddBillCommand) {
      await DatabaseHelper.instance.insertBill(Bill(
        name: confirmed.billName,
        amount: confirmed.amount,
        dueDay: confirmed.dueDay,
        type: confirmed.billType,
      ));
      messenger.showSnackBar(
        SnackBar(content: Text(AppStrings.t('voiceBillSaved'))),
      );
    } else if (confirmed is AddSupplyCommand) {
      await DatabaseHelper.instance.insertSupply(SupplyItem(
        name: confirmed.itemName,
        quantity: confirmed.quantity,
        category: confirmed.sectionKey,
        estimatedPrice: 0,
      ));
      messenger.showSnackBar(
        SnackBar(content: Text(AppStrings.t('voiceSupplySaved'))),
      );
    }
    _loadData();
  }

  Future<void> _loadData() async {
    final monthKey = currentMonthKey();
    final monthTotal = await DatabaseHelper.instance.getTotalForMonth(monthKey);
    final todayTotal =
        await DatabaseHelper.instance.getTotalForDay(DateTime.now());
    final totals =
        await DatabaseHelper.instance.getCategoryTotalsForMonth(monthKey);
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
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _voiceCommandCard(),
                  const SizedBox(height: 12),
                  _bankImportCard(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(AppStrings.t('monthSpent'),
                            formatPounds(_monthTotal), Colors.blue),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _summaryCard(AppStrings.t('todaySpent'),
                            formatPounds(_todayTotal), Colors.green),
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
                                  ? (_monthTotal / _totalBudget!)
                                      .clamp(0.0, 1.0)
                                  : 0,
                              color: _monthTotal > _totalBudget!
                                  ? Colors.red
                                  : Colors.blue,
                              minHeight: 10,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _monthTotal > _totalBudget!
                                  ? AppStrings.overBudgetBy(
                                      formatPounds(_monthTotal - _totalBudget!))
                                  : AppStrings.budgetRemaining(formatPounds(
                                      _totalBudget! - _monthTotal)),
                              style: TextStyle(
                                color: _monthTotal > _totalBudget!
                                    ? Colors.red
                                    : Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(AppStrings.t('expensesByCategory'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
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
                                    final color = Color(
                                        categoryColors[e.key] ?? 0xFF9E9E9E);
                                    final percent = _monthTotal > 0
                                        ? (e.value / _monthTotal * 100)
                                        : 0;
                                    return PieChartSectionData(
                                      value: e.value,
                                      title: '${percent.toStringAsFixed(0)}%',
                                      color: color,
                                      radius: 55,
                                      titleStyle: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            ..._categoryTotals.entries.map((e) {
                              final color =
                                  Color(categoryColors[e.key] ?? 0xFF9E9E9E);
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  children: [
                                    Container(
                                        width: 14, height: 14, color: color),
                                    const SizedBox(width: 8),
                                    Expanded(
                                        child: Text(
                                            AppStrings.categoryDisplay(e.key))),
                                    Text(formatPounds(e.value),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(AppStrings.t('recentExpenses'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_recent.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(AppStrings.t('noExpensesYet'),
                            textAlign: TextAlign.center),
                      ),
                    )
                  else
                    ..._recent.map((e) => Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Color(
                                  categoryColors[e.category] ?? 0xFF9E9E9E),
                              child: Text(
                                  AppStrings.categoryDisplay(e.category)
                                      .substring(0, 1),
                                  style: const TextStyle(color: Colors.white)),
                            ),
                            title: Text(e.note.isEmpty
                                ? AppStrings.categoryDisplay(e.category)
                                : e.note),
                            subtitle: Text(
                                '${AppStrings.categoryDisplay(e.category)} • ${e.date.day}/${e.date.month}/${e.date.year} • ${AppStrings.paymentDisplay(e.paymentMethod)}'),
                            trailing: Text(formatPounds(e.amount),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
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

  Widget _voiceCommandCard() {
    return ValueListenableBuilder<bool>(
      valueListenable: VoiceInputService.instance.listening,
      builder: (context, listening, _) {
        final heard = _lastHeard.trim();
        final colorScheme = Theme.of(context).colorScheme;
        return Card(
          child: InkWell(
            onTap: _toggleVoiceCommand,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: listening
                        ? Colors.red.withOpacity(0.15)
                        : colorScheme.primary.withOpacity(0.15),
                    child: Icon(
                      listening ? Icons.mic : Icons.mic_none,
                      color: listening ? Colors.red : colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listening
                              ? AppStrings.t('voiceListening')
                              : AppStrings.t('voiceCommandTitle'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          listening
                              ? (heard.isEmpty
                                  ? AppStrings.t('voiceSpeakNow')
                                  : '«$heard»')
                              : AppStrings.t('voiceCommandHint'),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// بطاقة استيراد كشف حساب بنكي (PDF أو CSV) من ملف على الجهاز.
  Widget _bankImportCard() {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: () async {
          final count = await pickAndImportBankStatement(context);
          if (count != null && count > 0 && mounted) _loadData();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: colorScheme.primary.withOpacity(0.15),
                child: Icon(
                  Icons.account_balance,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('importBankStatement'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t('importBankStatementHint'),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
            Text(value,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
