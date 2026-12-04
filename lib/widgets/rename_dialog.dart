// حوار إعادة التسمية المشترك: حقلان للاسم بالعربية والإنجليزية.
// يعيد ({String ar, String en}) عند الحفظ، أو null عند الإلغاء.
// الاسم العربي إلزامي، والإنجليزي اختياري (يُعرض العربي عند غيابه).
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';

Future<({String ar, String en})?> showRenameDialog(
  BuildContext context, {
  required String title,
  required String initialAr,
  required String initialEn,
}) async {
  final arController = TextEditingController(text: initialAr);
  final enController = TextEditingController(text: initialEn);
  final formKey = GlobalKey<FormState>();
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: arController,
              decoration:
                  InputDecoration(labelText: AppStrings.t('nameAr')),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? AppStrings.t('enterName')
                  : null,
            ),
            TextFormField(
              controller: enController,
              decoration:
                  InputDecoration(labelText: AppStrings.t('nameEn')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.t('cancel'))),
        ElevatedButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(ctx, true);
            }
          },
          child: Text(AppStrings.t('save')),
        ),
      ],
    ),
  );
  if (saved != true) return null;
  return (ar: arController.text.trim(), en: enController.text.trim());
}
