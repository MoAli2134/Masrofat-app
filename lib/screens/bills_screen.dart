// شاشة الفواتير المتكررة (إيجار، كهرباء، غاز، إنترنت...)
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_toggle.dart';
import '../models/models.dart';
import '../services/database_helper.dart';
import '../services/refresh_service.dart';
import '../widgets/rename_dialog.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  List<Bill> _bills = [];
  List<CustomBillType> _customBillTypes = [];
  Map<String, NameOverride> _overrides = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    RefreshService.instance.tick.addListener(_onRefreshTick);
    _loadData();
  }

  /// Reload when the tab becomes active again.
  void _onRefreshTick() => _loadData();

  @override
  void dispose() {
    RefreshService.instance.tick.removeListener(_onRefreshTick);
    super.dispose();
  }

  Future<void> _loadData() async {
    final list = await DatabaseHelper.instance.getAllBills();
    final types = await DatabaseHelper.instance.getAllCustomBillTypes();
    final overrides = await DatabaseHelper.instance.getNameOverrides();
    if (!mounted) return;
    setState(() {
      _bills = list;
      _customBillTypes = types;
      _overrides = {
        for (final o in overrides) '${o.kind}:${o.key}': o,
      };
      _loading = false;
    });
  }

  List<({String key, String Function() display})> get _allBillTypes {
    return [
      for (final t in billTypes)
        (
          key: t,
          display: () => AppStrings.billTypeDisplay(t, overrides: _overrides),
        ),
      for (final t in _customBillTypes)
        (
          key: t.key,
          display: () => t.displayName(AppStrings.isArabic),
        ),
    ];
  }

  Future<void> _renameBillType(String typeKey) async {
    final custom = _customBillTypes.where((t) => t.key == typeKey).toList();
    final isCustom = custom.isNotEmpty;
    final names = isCustom
        ? (ar: custom.first.nameAr, en: custom.first.nameEn)
        : AppStrings.billTypeNames(typeKey, overrides: _overrides);
    final renamed = await showRenameDialog(
      context,
      title: AppStrings.t('renameBillType'),
      initialAr: names.ar,
      initialEn: names.en,
      showDelete: isCustom,
      showReset: !isCustom && _overrides.containsKey('bill_type:$typeKey'),
    );
    if (renamed == null) return;
    if (renamed.deleteRequested) {
      await _deleteBillType(typeKey);
      return;
    }
    if (renamed.resetRequested) {
      await DatabaseHelper.instance.deleteNameOverride('bill_type', typeKey);
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('nameReset'))),
      );
      return;
    }
    if (isCustom) {
      await DatabaseHelper.instance.updateCustomBillType(
        custom.first.copyWith(nameAr: renamed.ar, nameEn: renamed.en),
      );
    } else {
      await DatabaseHelper.instance.setNameOverride(NameOverride(
        kind: 'bill_type',
        key: typeKey,
        nameAr: renamed.ar,
        nameEn: renamed.en,
      ));
    }
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.t('renamed'))),
    );
  }

  /// Deletes a custom bill type (with confirmation). Bills that used
  /// it are reassigned to 'other' in the database, so none is left
  /// pointing at a deleted type.
  Future<void> _deleteBillType(String typeKey) async {
    final display = AppStrings.billTypeDisplay(typeKey,
        customTypes: _customBillTypes, overrides: _overrides);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(AppStrings.t('deleteBillType')),
        content: Text(AppStrings.t('confirmDeleteBillType', {'name': display})),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppStrings.t('cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppStrings.t('delete'),
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await DatabaseHelper.instance.deleteCustomBillType(typeKey);
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.t('deleted'))),
    );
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

  Future<String?> _showAddCustomBillTypeDialog(
      BuildContext parentContext) async {
    final arController = TextEditingController();
    final enController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: parentContext,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('addCustomBillType')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: arController,
                  decoration: InputDecoration(
                      labelText: AppStrings.t('billTypeNameAr')),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? AppStrings.t('enterTypeName')
                      : null,
                ),
                TextFormField(
                  controller: enController,
                  decoration: InputDecoration(
                      labelText: AppStrings.t('billTypeNameEn')),
                ),
              ],
            ),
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
            child: Text(AppStrings.t('add')),
          ),
        ],
      ),
    );
    if (saved != true) return null;
    final key = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    await DatabaseHelper.instance.insertCustomBillType(CustomBillType(
      key: key,
      nameAr: arController.text.trim(),
      nameEn: enController.text.trim(),
    ));
    return key;
  }

  Future<void> _showBillDialog({Bill? bill}) async {
    final nameController = TextEditingController(text: bill?.name ?? '');
    final amountController = TextEditingController(
      text: bill == null ? '' : bill.amount.toStringAsFixed(2),
    );
    final dayController = TextEditingController(
      text: bill == null ? '1' : bill.dueDay.toString(),
    );
    String type = bill?.type ?? 'other';
    if (!billTypes.contains(type) &&
        !_customBillTypes.any((t) => t.key == type)) {
      type = 'other';
    }
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(bill == null
              ? AppStrings.t('addBill')
              : AppStrings.t('editBill')),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(
                        labelText: AppStrings.t('billName'),
                        hintText: AppStrings.t('billNameHint')),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? AppStrings.t('enterBillName')
                        : null,
                  ),
                  DropdownButtonFormField<String>(
                    value: type,
                    isExpanded: true,
                    decoration:
                        InputDecoration(labelText: AppStrings.t('billType')),
                    items: _allBillTypes
                        .map((t) => DropdownMenuItem(
                            value: t.key,
                            child: Text(t.display(),
                                overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => type = v!),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      icon: const Icon(Icons.edit, size: 18),
                      label: Text(AppStrings.t('renameBillType')),
                      onPressed: () async {
                        await _renameBillType(type);
                        final overrides =
                            await DatabaseHelper.instance.getNameOverrides();
                        final types = await DatabaseHelper.instance
                            .getAllCustomBillTypes();
                        setDialogState(() {
                          _overrides = {
                            for (final o in overrides) '${o.kind}:${o.key}': o,
                          };
                          _customBillTypes = types;
                          // The type may have been deleted from the rename
                          // dialog; fall back to 'other' so the dropdown
                          // never holds a value that no longer exists.
                          if (!billTypes.contains(type) &&
                              !types.any((t) => t.key == type)) {
                            type = 'other';
                          }
                        });
                      },
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(AppStrings.t('addCustomBillType')),
                      onPressed: () async {
                        final newKey = await _showAddCustomBillTypeDialog(ctx);
                        if (newKey != null) {
                          final types = await DatabaseHelper.instance
                              .getAllCustomBillTypes();
                          setDialogState(() {
                            _customBillTypes = types;
                            type = newKey;
                          });
                        }
                      },
                    ),
                  ),
                  TextFormField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                        labelText: AppStrings.t('amount'), prefixText: '£ '),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      if (n == null || n <= 0) {
                        return AppStrings.t('enterValidAmountShort');
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: dayController,
                    keyboardType: TextInputType.number,
                    decoration:
                        InputDecoration(labelText: AppStrings.t('dueDay')),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 1 || n > 31) {
                        return AppStrings.t('enterDay');
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(AppStrings.t('cancel'))),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context, true);
                }
              },
              child: Text(AppStrings.t('save')),
            ),
          ],
        ),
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
      type: type,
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
        title: Text(AppStrings.t('deleteBill')),
        content: Text(AppStrings.confirmDeleteBill(bill.name)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppStrings.t('cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppStrings.t('delete'),
                style: const TextStyle(color: Colors.red)),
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
      appBar: AppBar(
        title: Text(AppStrings.t('recurringBills')),
        actions: const [LanguageToggleButton()],
      ),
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
                        children: [
                          Expanded(
                            child: Column(children: [
                              Text(AppStrings.t('totalBills'),
                                  textAlign: TextAlign.center),
                              Text(formatPounds(_totalThisMonth),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                            ]),
                          ),
                          Expanded(
                            child: Column(children: [
                              Text(AppStrings.t('paidThisMonth'),
                                  textAlign: TextAlign.center),
                              Text(formatPounds(_paidThisMonth),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.green)),
                            ]),
                          ),
                          Expanded(
                            child: Column(children: [
                              Text(AppStrings.t('remaining'),
                                  textAlign: TextAlign.center),
                              Text(
                                  formatPounds(
                                      _totalThisMonth - _paidThisMonth),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.orange)),
                            ]),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _bills.isEmpty
                      ? Center(
                          child: Text(
                            AppStrings.t('noBillsYet'),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.builder(
                          itemCount: _bills.length,
                          itemBuilder: (_, i) {
                            final b = _bills[i];
                            final paid = b.paidThisMonth;
                            // Clamp the due day to this month's last day,
                            // so a bill due on the 29th-31st is flagged
                            // overdue correctly in short months.
                            final lastDay =
                                DateTime(now.year, now.month + 1, 0).day;
                            final effectiveDueDay = b.dueDay.clamp(1, lastDay);
                            final overdue = !paid && now.day > effectiveDueDay;
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              child: ListTile(
                                leading: Checkbox(
                                  value: paid,
                                  onChanged: (_) => _togglePaid(b),
                                ),
                                title: Text(
                                  b.name,
                                  style: TextStyle(
                                      decoration: paid
                                          ? TextDecoration.lineThrough
                                          : null),
                                ),
                                subtitle: Text(
                                  '${AppStrings.billTypeDisplay(b.type, customTypes: _customBillTypes, overrides: _overrides)} • ${AppStrings.dueDayText(b.dueDay)}${overdue ? ' • ${AppStrings.t('overdue')}' : ''}${paid ? ' • ${AppStrings.t('paidSuffix')}' : ''}',
                                  style: TextStyle(
                                      color: overdue ? Colors.red : null),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(formatPounds(b.amount),
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                    ),
                                    IconButton(
                                        icon: const Icon(Icons.edit, size: 20),
                                        onPressed: () =>
                                            _showBillDialog(bill: b)),
                                    IconButton(
                                        icon: const Icon(Icons.delete,
                                            size: 20, color: Colors.red),
                                        onPressed: () => _confirmDelete(b)),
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
        heroTag: 'fabBills',
        onPressed: () => _showBillDialog(),
        tooltip: AppStrings.t('addBill'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
