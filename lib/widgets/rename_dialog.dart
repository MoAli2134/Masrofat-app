// حوار إعادة التسمية المشترك: حقلان للاسم بالعربية والإنجليزية.
// يعيد RenameResult عند الحفظ أو عند طلب حذف أو إعادة الاسم الأصلي،
// أو null عند الإلغاء.
// الاسم العربي إلزامي، والإنجليزي اختياري (يُعرض العربي عند غيابه).
// showDelete: إظهار زر حذف (للعناصر المخصصة فقط).
// showReset: إظهار زر إعادة الاسم الأصلي (للعناصر الجاهزة المُعاد
// تسميتها فقط).
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';

typedef RenameResult = ({
  String ar,
  String en,
  bool deleteRequested,
  bool resetRequested,
});

Future<RenameResult?> showRenameDialog(
  BuildContext context, {
  required String title,
  required String initialAr,
  required String initialEn,
  bool showDelete = false,
  bool showReset = false,
}) async {
  final arController = TextEditingController(text: initialAr);
  final enController = TextEditingController(text: initialEn);
  final formKey = GlobalKey<FormState>();
  final action = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: arController,
                decoration: InputDecoration(labelText: AppStrings.t('nameAr')),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.t('enterName')
                    : null,
              ),
              TextFormField(
                controller: enController,
                decoration: InputDecoration(labelText: AppStrings.t('nameEn')),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (showReset)
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'reset'),
            child: Text(AppStrings.t('resetName')),
          ),
        if (showDelete)
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'delete'),
            child: Text(AppStrings.t('delete'),
                style: const TextStyle(color: Colors.red)),
          ),
        TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: Text(AppStrings.t('cancel'))),
        ElevatedButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(ctx, 'save');
            }
          },
          child: Text(AppStrings.t('save')),
        ),
      ],
    ),
  );
  if (action == 'delete') {
    return (ar: '', en: '', deleteRequested: true, resetRequested: false);
  }
  if (action == 'reset') {
    return (ar: '', en: '', deleteRequested: false, resetRequested: true);
  }
  if (action != 'save') return null;
  return (
    ar: arController.text.trim(),
    en: enController.text.trim(),
    deleteRequested: false,
    resetRequested: false,
  );
}
