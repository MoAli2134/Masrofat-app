// مسار استيراد كشف حساب بنكي من ملف على الجهاز (PDF أو CSV)،
// يعمل بالكامل دون إنترنت: اختيار الملف، استخراج النص، التحليل،
// منع التكرار الواعي بالعدد، ثم شاشة المراجعة قبل أي حفظ.
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:read_pdf_text/read_pdf_text.dart';

import '../l10n/app_strings.dart';
import '../screens/bank_statement_review_screen.dart';
import '../widgets/bank_import_diagnostic.dart';
import 'bank_statement_parser.dart';
import 'database_helper.dart';
import 'refresh_service.dart';

/// يفتح منتقي الملفات ويقود الاستيراد حتى شاشة المراجعة.
/// يعيد عدد المعاملات المستوردة، أو null عند الإلغاء/الفشل
/// (مع رسالة واضحة للمستخدم في حالة الفشل).
Future<int?> pickAndImportBankStatement(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);

  FilePickerResult? picked;
  try {
    picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'csv'],
      withData: true,
    );
  } catch (_) {
    messenger.showSnackBar(
      SnackBar(content: Text(AppStrings.t('bankImportFailed'))),
    );
    return null;
  }
  if (picked == null || picked.files.isEmpty) return null;
  final file = picked.files.single;
  final extension = (file.extension ?? '').toLowerCase();

  try {
    final BankStatementParseResult result;
    if (extension == 'pdf') {
      final path = file.path;
      if (path == null || path.isEmpty) {
        throw const BankStatementParseException('unrecognised');
      }
      // استخراج نص PDF على الجهاز (PDFBox) دون إنترنت.
      final text = await ReadPdfText.getPDFtext(path);
      result = parseLloydsPdfText(text);
    } else {
      final bytes = file.bytes ??
          (file.path != null ? await File(file.path!).readAsBytes() : null);
      if (bytes == null || bytes.isEmpty) {
        throw const BankStatementParseException('empty');
      }
      String text;
      try {
        text = utf8.decode(bytes);
      } on FormatException {
        // بعض صادرات البنوك بترميز لاتيني قديم.
        text = latin1.decode(bytes);
      }
      result = parseBankStatementCsv(text);
    }

    if (result.transactions.isEmpty) {
      // لا إنفاق: رسالة واضحة مع تشخيص آمن للمشاركة (أعداد
      // وأسطر مخفية الأرقام) حتى نعرف سبب الفشل دون رؤية الكشف.
      await _showImportDiagnostic(
        navigator,
        AppStrings.t('bankImportNoSpending'),
        result.diagnostic,
      );
      return 0;
    }

    final existingCounts =
        await DatabaseHelper.instance.getImportedFingerprintCounts();
    markBankStatementDuplicates(result.transactions, existingCounts);

    final count = await navigator.push<int>(
      MaterialPageRoute(
        builder: (_) => BankStatementReviewScreen(result: result),
      ),
    );
    if (count != null && count > 0) {
      RefreshService.instance.requestRefresh();
      messenger.showSnackBar(
        SnackBar(content: Text(AppStrings.bankImportedCount(count))),
      );
    }
    return count;
  } on BankStatementParseException catch (e) {
    await _showImportDiagnostic(
      navigator,
      AppStrings.t(
        switch (e.code) {
          'empty' => 'bankImportEmptyFile',
          'noText' => 'bankImportNoText',
          _ => 'bankImportUnrecognised',
        },
      ),
      e.diagnostic,
    );
    return null;
  } catch (_) {
    await _showImportMessage(
      navigator,
      AppStrings.t('bankImportFailed'),
    );
    return null;
  }
}

Future<void> _showImportMessage(
  NavigatorState navigator,
  String message,
) async {
  if (!navigator.mounted) return;
  await showDialog<void>(
    context: navigator.context,
    builder: (dialogContext) => AlertDialog(
      title: Text(AppStrings.t('importBankStatement')),
      content: SingleChildScrollView(child: Text(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(AppStrings.t('ok')),
        ),
      ],
    ),
  );
}

/// رسالة مع قسم التشخيص إن توفر، وإلا رسالة وحدها.
Future<void> _showImportDiagnostic(
  NavigatorState navigator,
  String message,
  BankImportDiagnostic? diagnostic,
) async {
  if (!navigator.mounted) return;
  if (diagnostic == null) {
    await _showImportMessage(navigator, message);
    return;
  }
  await showBankImportDiagnosticDialog(
    navigator.context,
    message: message,
    diagnostic: diagnostic,
  );
}
