// شاشة الفواتير المتكررة (إيجار، كهرباء، غاز، إنترنت...)
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/database_helper.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  List<Bill> _bills = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final list = await DatabaseHelper.instance.getAllBills();
    if (!mounted) return;
    setState(() {
      _bills = list;
      _loading = false;
    });
  }

  double get _totalThisMonth {
    double total = 0;
    for (final b in _bills) {
      total += b.amount;
    }
    return total;
  }

  double get _paidThisMonth {
    double total = 0;
    for (final b in _bills) {
      if (b.paidThisMonth) total += b.amount;
    }
    return total;
  }

  Future<void> _togglePaid(Bill bill) async {
    final monthKey = currentMonthKey();
    final updated = bill.paidThisMonth
        ? bill.copyWith(isPaid: false, paidMonth: '')
        : bill.copyWith(isPaid: true, paidMonth: monthKey);
    await DatabaseHelper.instance.updateBill(updated);
    _loadData();
  }

  Future<void> _showBillDialog({Bill? bill}) async {
    final nameController = TextEditingController(text: bill?.name ?? '');
    final amountController = TextEditingController(
      text: bill == null ? '' : bill.amount.toStringAsFixed(2),
    );
    final dayController = TextEditingController(
      text: bill == null ? '1' : bill.dueDay.toString(),
    );
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(bill == null ? 'إضافة فاتورة' : 'تعديل فاتورة'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'اسم الفاتورة', hintText: 'مثال: إيجار، كهرباء، إنترنت'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'اكتب اسم الفاتورة' : null,
              ),
              TextFormField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'المبلغ (£)', prefixText: '£ '),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  if (n == null || n <= 0) return 'اكتب مبلغاً صحيحاً';
                  return null;
                },
              ),
              TextFormField(
                controller: dayController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'يوم الاستحقاق في الشهر (1-31)'),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n < 1 || n > 31) return 'اكتب يوماً بين 1 و 31';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(context, true);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (saved != true) return;
    final newBill = Bill(
      id: bill?.id,
      name: nameController.text.trim(),
      amount: double.parse(amountController.text.trim()),
      dueDay: int.parse(dayController.text.trim()),
      isPaid: bill?.isPaid ?? false,
      paidMonth: bill?.paidMonth ?? '',
    );
    if (bill == null) {
      await DatabaseHelper.instance.insertBill(newBill);
    } else {
      await DatabaseHelper.instance.updateBill(newBill);
    }
    _loadData();
  }

  Future<void> _confirmDelete(Bill bill) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف الفاتورة'),
        content: Text('هل تريد حذف فاتورة "${bill.name}"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseHelper.instance.deleteBill(bill.id!);
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('الفواتير المتكررة')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(children: [
                            const Text('إجمالي الفواتير'),
                            Text(formatPounds(_totalThisMonth), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ]),
                          Column(children: [
                            const Text('المدفوع هذا الشهر'),
                            Text(formatPounds(_paidThisMonth), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green)),
                          ]),
                          Column(children: [
                            const Text('المتبقي'),
                            Text(formatPounds(_totalThisMonth - _paidThisMonth), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange)),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _bills.isEmpty
                      ? const Center(
                          child: Text(
                            'لا توجد فواتير بعد.\nاضغط على زر + لإضافة فاتورة مثل الإيجار أو الكهرباء.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.builder(
                          itemCount: _bills.length,
                          itemBuilder: (_, i) {
                            final b = _bills[i];
                            final paid = b.paidThisMonth;
                            final overdue = !paid && now.day > b.dueDay;
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: ListTile(
                                leading: Checkbox(
                                  value: paid,
                                  onChanged: (_) => _togglePaid(b),
                                ),
                                title: Text(
                                  b.name,
                                  style: TextStyle(decoration: paid ? TextDecoration.lineThrough : null),
                                ),
                                subtitle: Text(
                                  'يوم ${b.dueDay} من كل شهر${overdue ? ' • متأخرة هذا الشهر' : ''}${paid ? ' • مدفوعة هذا الشهر' : ''}',
                                  style: TextStyle(color: overdue ? Colors.red : null),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(formatPounds(b.amount), style: const TextStyle(fontWeight: FontWeight.bold)),
                                    IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: () => _showBillDialog(bill: b)),
                                    IconButton(icon: const Icon(Icons.delete, size: 20, color: Colors.red), onPressed: () => _confirmDelete(b)),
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
        onPressed: () => _showBillDialog(),
        tooltip: 'إضافة فاتورة',
        child: const Icon(Icons.add),
      ),
    );
  }
}
