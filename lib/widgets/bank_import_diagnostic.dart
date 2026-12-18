// عرض تشخيص استيراد كشف الحساب: أعداد وأسطر من منطقة
// المعاملات مع إخفاء كل رقم بنقطة، وزر لنسخ التشخيص. الأسطر
// تصل هنا مخفية الأرقام أصلاً من المحلّل، فالعرض آمن
// للتصوير والمشاركة، وأسطر الترويسة (الاسم والعنوان)
// لا تدخل العيّنة أصلاً.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';
import '../services/bank_statement_parser.dart';

/// نص التشخيص القابل للنسخ، بالتسميات المحلية نفسها المعروضة
/// على الشاشة. لا يحمل أي رقم من الكشف: الأسطر مخفية الأرقام،
/// والأعداد الباقية هي عدّادات فقط.
String formatBankImportDiagnostic(BankImportDiagnostic diagnostic) {
  final d = diagnostic;
  final lines = <String>[
    'Mo House — ${AppStrings.t('bankDiagnosticTitle')}',
    '${AppStrings.t('bankDiagnosticFileType')}: ${d.fileType}',
    '${AppStrings.t('bankDiagnosticLines')}: ${d.extractedLineCount}',
    '${AppStrings.t('bankDiagnosticDateLines')}: ${d.dateLikeLineCount}',
    '${AppStrings.t('bankDiagnosticAmountLines')}: ${d.amountLikeLineCount}',
    '${AppStrings.t('bankDiagnosticUnparsed')}: ${d.unparsedCount}',
    '${AppStrings.t('bankDiagnosticCredits')}: ${d.creditCount}',
    '${AppStrings.t('bankDiagnosticSpending')}: ${d.spendingCount}',
    if (d.usedColumnFallback) AppStrings.t('bankDiagnosticFallback'),
    if (d.usedBlockFallback)
      AppStrings.t('bankDiagnosticBlockFallback'),
    '${AppStrings.t('bankDiagnosticSample')}:',
    ...d.maskedSampleLines,
  ];
  return lines.join('\n');
}

/// قسم التشخيص داخل حوار: تلميح الأمان، العدّادات، أول الأسطر
/// المخفية، وزر النسخ.
class BankImportDiagnosticView extends StatelessWidget {
  final BankImportDiagnostic diagnostic;

  const BankImportDiagnosticView({super.key, required this.diagnostic});

  @override
  Widget build(BuildContext context) {
    final d = diagnostic;
    Widget countRow(String labelKey, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text('${AppStrings.t(labelKey)}: $value'),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppStrings.t('bankDiagnosticHint'),
          style: const TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 8),
        countRow('bankDiagnosticFileType', d.fileType),
        countRow('bankDiagnosticLines', '${d.extractedLineCount}'),
        countRow('bankDiagnosticDateLines', '${d.dateLikeLineCount}'),
        countRow('bankDiagnosticAmountLines', '${d.amountLikeLineCount}'),
        countRow('bankDiagnosticUnparsed', '${d.unparsedCount}'),
        countRow('bankDiagnosticCredits', '${d.creditCount}'),
        countRow('bankDiagnosticSpending', '${d.spendingCount}'),
        if (d.usedColumnFallback) ...[
          const SizedBox(height: 4),
          Text(AppStrings.t('bankDiagnosticFallback')),
        ],
        if (d.usedBlockFallback) ...[
          const SizedBox(height: 4),
          Text(AppStrings.t('bankDiagnosticBlockFallback')),
        ],
        if (d.maskedSampleLines.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            AppStrings.t('bankDiagnosticSample'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(8),
            ),
            // أسطر الكشف إنجليزية الاتجاه دائماً حتى في الواجهة
            // العربية، حتى تُقرأ بنيتها كما هي.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                d.maskedSampleLines.join('\n'),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const ValueKey('bank_copy_diagnostic'),
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: formatBankImportDiagnostic(d)),
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppStrings.t('bankDiagnosticCopied')),
                ),
              );
            },
            icon: const Icon(Icons.copy),
            label: Text(AppStrings.t('bankCopyDiagnostic')),
          ),
        ),
      ],
    );
  }
}

/// حوار رسالة الاستيراد مع قسم التشخيص أسفلها، محتواه قابل
/// للتمرير حتى لا يغطي شيئاً على الشاشات الضيقة.
Future<void> showBankImportDiagnosticDialog(
  BuildContext context, {
  String? message,
  required BankImportDiagnostic diagnostic,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(AppStrings.t('importBankStatement')),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message != null) ...[
              Text(message),
              const SizedBox(height: 12),
            ],
            BankImportDiagnosticView(diagnostic: diagnostic),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(AppStrings.t('ok')),
        ),
      ],
    ),
  );
}
