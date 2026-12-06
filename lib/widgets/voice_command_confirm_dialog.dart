// نافذة تأكيد الأمر الصوتي قبل الحفظ.
// تعرض ما فهمه التطبيق من الأمر (النوع/القسم، الاسم، المبلغ، يوم
// الاستحقاق، الكمية) مع إمكانية تعديل كل حقل، ولا يُحفظ شيء
// قبل أن يضغط المستخدم "حفظ". ونافذة "لم أفهم" مع أمثلة
// وزر لإعادة المحاولة.
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../models/supply_catalog.dart';
import '../services/voice_command_parser.dart';

/// يعرض نافذة تأكيد الأمر الصوتي، ويعيد الأمر بعد تعديل حقوله،
/// أو null عند الإلغاء.
Future<VoiceCommand?> showVoiceCommandConfirmDialog(
  BuildContext context, {
  required VoiceCommand command,
  required String transcript,
}) {
  return showDialog<VoiceCommand>(
    context: context,
    builder: (_) => VoiceCommandConfirmDialog(
      command: command,
      transcript: transcript,
    ),
  );
}

/// يعرض نافذة "لم أفهم الأمر" مع أمثلة، ويعيد true عند اختيار
/// إعادة المحاولة، وfalse عند الإلغاء.
/// عند تمرير errorKind (نوع خطأ التعرف: no_match / timeout /
/// network / audio / unavailable) تُعرض رسالة السبب داخل النافذة.
Future<bool> showVoiceNotUnderstoodDialog(
  BuildContext context, {
  required String transcript,
  String? errorKind,
}) async {
  final retry = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(AppStrings.t('voiceNotUnderstood')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (transcript.isNotEmpty) ...[
              Text(
                '${AppStrings.t('voiceHeard')} «$transcript»',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 12),
            ],
            if (errorKind != null) ...[
              Text(AppStrings.voiceErrorMessage(errorKind)),
              const SizedBox(height: 12),
            ],
            Text(AppStrings.t('voiceNotUnderstoodHint')),
            const SizedBox(height: 8),
            Text('• ${AppStrings.t('voiceExampleBill')}'),
            Text('• ${AppStrings.t('voiceExampleBillDay')}'),
            Text('• ${AppStrings.t('voiceExampleSupply')}'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(AppStrings.t('cancel')),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(AppStrings.t('voiceTryAgain')),
        ),
      ],
    ),
  );
  return retry ?? false;
}

class VoiceCommandConfirmDialog extends StatefulWidget {
  final VoiceCommand command;
  final String transcript;

  const VoiceCommandConfirmDialog({
    super.key,
    required this.command,
    required this.transcript,
  });

  @override
  State<VoiceCommandConfirmDialog> createState() =>
      _VoiceCommandConfirmDialogState();
}

class _VoiceCommandConfirmDialogState
    extends State<VoiceCommandConfirmDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _dayController;
  late final TextEditingController _quantityController;
  late String _billType;
  late String _sectionKey;

  bool get _isBill => widget.command is AddBillCommand;

  @override
  void initState() {
    super.initState();
    final command = widget.command;
    if (command is AddBillCommand) {
      _nameController = TextEditingController(text: command.billName);
      _amountController = TextEditingController(
        text: command.amount.toStringAsFixed(2),
      );
      _dayController =
          TextEditingController(text: command.dueDay.toString());
      _quantityController = TextEditingController(text: '1');
      _billType = command.billType;
      _sectionKey = 'other';
    } else {
      final supply = command as AddSupplyCommand;
      _nameController = TextEditingController(text: supply.itemName);
      _amountController = TextEditingController();
      _dayController = TextEditingController();
      _quantityController =
          TextEditingController(text: supply.quantity.toString());
      _billType = 'other';
      _sectionKey = supply.sectionKey;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _dayController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_isBill) {
      Navigator.pop(
        context,
        AddBillCommand(
          billType: _billType,
          billName: _nameController.text.trim(),
          amount: double.parse(_amountController.text.trim()),
          dueDay: int.parse(_dayController.text.trim()),
        ),
      );
    } else {
      Navigator.pop(
        context,
        AddSupplyCommand(
          itemName: _nameController.text.trim(),
          sectionKey: _sectionKey,
          quantity: int.parse(_quantityController.text.trim()),
          matched: (widget.command as AddSupplyCommand).matched,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppStrings.t(
          _isBill ? 'voiceConfirmBill' : 'voiceConfirmSupply')),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${AppStrings.t('voiceHeard')} «${widget.transcript}»',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: AppStrings.t(
                      _isBill ? 'billName' : 'itemName'),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? AppStrings.t(
                        _isBill ? 'enterBillName' : 'enterItemName')
                    : null,
              ),
              if (_isBill) ...[
                DropdownButtonFormField<String>(
                  value: _billType,
                  isExpanded: true,
                  decoration: InputDecoration(
                      labelText: AppStrings.t('billType')),
                  items: billTypes
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(
                              AppStrings.billTypeDisplay(t),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _billType = v!),
                ),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: AppStrings.t('amount'),
                    prefixText: '£ ',
                  ),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) {
                      return AppStrings.t('enterValidAmountShort');
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _dayController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: AppStrings.t('dueDay')),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n < 1 || n > 31) {
                      return AppStrings.t('enterDay');
                    }
                    return null;
                  },
                ),
              ] else ...[
                DropdownButtonFormField<String>(
                  value: _sectionKey,
                  isExpanded: true,
                  decoration: InputDecoration(
                      labelText: AppStrings.t('section')),
                  items: presetSupplySections
                      .map((s) => DropdownMenuItem(
                            value: s.key,
                            child: Text(
                              AppStrings.supplySectionDisplay(s.key),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _sectionKey = v!),
                ),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: AppStrings.t('quantity')),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n < 1) {
                      return AppStrings.t('enterValidQuantity');
                    }
                    return null;
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppStrings.t('cancel')),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text(AppStrings.t('save')),
        ),
      ],
    );
  }
}
