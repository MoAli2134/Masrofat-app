// شاشة إضافة / تعديل مصروف
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_toggle.dart';
import '../models/models.dart';
import '../services/database_helper.dart';
import '../widgets/voice_mic_button.dart';

class AddExpenseScreen extends StatefulWidget {
  final Expense? expense; // إذا كان موجوداً فهي عملية تعديل

  const AddExpenseScreen({super.key, this.expense});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String _category = expenseCategories.first;
  String _paymentMethod = paymentMethods.first;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    if (e != null) {
      _amountController.text = e.amount.toStringAsFixed(2);
      _noteController.text = e.note;
      _category = e.category;
      _paymentMethod = e.paymentMethod;
      _date = e.date;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final amount = double.parse(_amountController.text.trim());
    final expense = Expense(
      id: widget.expense?.id,
      amount: amount,
      category: _category,
      date: _date,
      note: _noteController.text.trim(),
      paymentMethod: _paymentMethod,
    );
    try {
      if (widget.expense == null) {
        await DatabaseHelper.instance.insertExpense(expense);
      } else {
        await DatabaseHelper.instance.updateExpense(expense);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('saveFailed'))),
      );
      return;
    }
    if (!mounted) return;
    // Pop the saved expense's month key so the Expenses list can jump
    // to that month instead of the expense "disappearing".
    Navigator.pop(
      context,
      '${_date.year}-${_date.month.toString().padLeft(2, '0')}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.expense != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? AppStrings.t('editExpense') : AppStrings.t('addExpense')),
        actions: const [LanguageToggleButton()],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: AppStrings.t('amount'),
                prefixText: '£ ',
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return AppStrings.t('enterAmount');
                final n = double.tryParse(v.trim());
                if (n == null || n <= 0) return AppStrings.t('enterValidAmount');
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: InputDecoration(labelText: AppStrings.t('category'), border: const OutlineInputBorder()),
              items: expenseCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(AppStrings.categoryDisplay(c))))
                  .toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(AppStrings.t('date')),
              subtitle: Text('${_date.day}/${_date.month}/${_date.year}'),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickDate,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _paymentMethod,
              decoration: InputDecoration(labelText: AppStrings.t('paymentMethod'), border: const OutlineInputBorder()),
              items: paymentMethods
                  .map((m) => DropdownMenuItem(value: m, child: Text(AppStrings.paymentDisplay(m))))
                  .toList(),
              onChanged: (v) => setState(() => _paymentMethod = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: AppStrings.t('noteOptional'),
                hintText: AppStrings.t('noteHint'),
                border: const OutlineInputBorder(),
                suffixIcon: VoiceMicButton(controller: _noteController),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              child: Text(_saving ? AppStrings.t('saving') : (isEdit ? AppStrings.t('saveChanges') : AppStrings.t('saveExpense'))),
            ),
          ],
        ),
      ),
    );
  }
}
