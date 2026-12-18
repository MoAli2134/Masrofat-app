// شاشة مراجعة كشف حساب بنكي قبل الاستيراد.
// تعرض كل معاملة إنفاق: التاريخ والوصف والمبلغ وفئة قابلة
// للتغيير وخانة تضمين/استبعاد. المكررة (بمنع تكرار واعٍ بالعدد)
// معلّمة ومستبعدة افتراضياً ويمكن إعادة تضمينها يدوياً.
// لا يُحفظ شيء قبل الضغط على "استيراد".
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../services/bank_statement_parser.dart';
import '../services/database_helper.dart';
import '../widgets/bank_import_diagnostic.dart';

class BankStatementReviewScreen extends StatefulWidget {
  final BankStatementParseResult result;

  const BankStatementReviewScreen({super.key, required this.result});

  @override
  State<BankStatementReviewScreen> createState() =>
      _BankStatementReviewScreenState();
}

class _BankStatementReviewScreenState extends State<BankStatementReviewScreen> {
  bool _saving = false;

  List<BankStatementTransaction> get _items => widget.result.transactions;

  String _formatDate(DateTime date) => '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _import() async {
    if (_saving) return;
    final included = _items.where((t) => t.included).toList();
    if (included.isEmpty) return;
    setState(() => _saving = true);
    try {
      final count =
          await DatabaseHelper.instance.importExpensesWithFingerprints([
        for (final t in included)
          (
            expense: Expense(
              amount: t.amount,
              category: t.category,
              date: t.date,
              note: t.description,
              paymentMethod: 'بطاقة',
            ),
            fingerprint: t.fingerprint,
            source: t.source,
          ),
      ]);
      if (!mounted) return;
      Navigator.pop(context, count);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('bankImportFailed'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('reviewBankStatement')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('reviewBankStatementHint'),
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.bankImportSummary(
                    toImport: result.includedCount,
                    duplicates: result.duplicateCount,
                    creditsIgnored: result.creditCount,
                    malformed: result.malformedCount,
                  ),
                  key: const ValueKey('bank_import_summary'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (result.diagnostic != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      key: const ValueKey('bank_diagnostic_button'),
                      onPressed: () => showBankImportDiagnosticDialog(
                        context,
                        diagnostic: result.diagnostic!,
                      ),
                      icon: const Icon(Icons.info_outline, size: 18),
                      label: Text(AppStrings.t('bankDiagnosticTitle')),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _items.length,
              itemBuilder: (_, index) {
                final item = _items[index];
                return _BankTransactionRow(
                  key: ValueKey('bank_item_$index'),
                  item: item,
                  dateText: _formatDate(item.date),
                  onChanged: () => setState(() {}),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.t('receiptTotal'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      Text(
                        formatPounds(result.includedTotal),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed:
                              _saving ? null : () => Navigator.pop(context, 0),
                          child: Text(AppStrings.t('cancel')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          key: const ValueKey('bank_import_button'),
                          onPressed: (_saving || result.includedCount == 0)
                              ? null
                              : _import,
                          child: Text(AppStrings.t('importAction')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// صف معاملة واحدة: خانة تضمين + وصف وتاريخ ومبلغ، ثم فئة منسدلة.
/// المكررة تحمل علامة "مستوردة من قبل" وتُعرض باهتة.
class _BankTransactionRow extends StatelessWidget {
  final BankStatementTransaction item;
  final String dateText;
  final VoidCallback onChanged;

  const _BankTransactionRow({
    super.key,
    required this.item,
    required this.dateText,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final dimmed = !item.included;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Opacity(
          opacity: dimmed ? 0.55 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: item.included,
                    onChanged: (v) {
                      item.included = v ?? true;
                      onChanged();
                    },
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateText,
                          style: const TextStyle(color: Colors.grey),
                        ),
                        if (item.isDuplicate) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.copy_all,
                                  size: 16, color: Colors.orange),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  AppStrings.t('bankAlreadyImported'),
                                  style: const TextStyle(color: Colors.orange),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatPounds(item.amount),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                value: item.category,
                isExpanded: true,
                decoration:
                    InputDecoration(labelText: AppStrings.t('category')),
                items: expenseCategories
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(
                            AppStrings.categoryDisplay(c),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  item.category = v;
                  onChanged();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
