// شاشة مستلزمات البيت: قائمة تسوق (أكل، تنظيف، أخرى)
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_toggle.dart';
import '../models/models.dart';
import '../services/database_helper.dart';

class SuppliesScreen extends StatefulWidget {
  const SuppliesScreen({super.key});

  @override
  State<SuppliesScreen> createState() => _SuppliesScreenState();
}

class _SuppliesScreenState extends State<SuppliesScreen> {
  List<SupplyItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final list = await DatabaseHelper.instance.getAllSupplies();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  double get _remainingTotal {
    double total = 0;
    for (final item in _items) {
      if (!item.isPurchased) total += item.estimatedPrice * item.quantity;
    }
    return total;
  }

  int get _remainingCount => _items.where((i) => !i.isPurchased).length;
  int get _purchasedCount => _items.where((i) => i.isPurchased).length;

  Future<void> _togglePurchased(SupplyItem item) async {
    await DatabaseHelper.instance.updateSupply(
      item.copyWith(isPurchased: !item.isPurchased),
    );
    _loadData();
  }

  Future<void> _showAddDialog() async {
    final nameController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    final priceController = TextEditingController(text: '0');
    String category = supplyCategories.first;
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(AppStrings.t('addItem')),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(labelText: AppStrings.t('itemName'), hintText: AppStrings.t('itemNameHint')),
                  validator: (v) => (v == null || v.trim().isEmpty) ? AppStrings.t('enterItemName') : null,
                ),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: InputDecoration(labelText: AppStrings.t('category')),
                  items: supplyCategories
                      .map((c) => DropdownMenuItem(value: c, child: Text(AppStrings.supplyCategoryDisplay(c))))
                      .toList(),
                  onChanged: (v) => setDialogState(() => category = v!),
                ),
                TextFormField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: AppStrings.t('quantity')),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n < 1) return AppStrings.t('enterValidQuantity');
                    return null;
                  },
                ),
                TextFormField(
                  controller: priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.t('estimatedPrice'), prefixText: '£ '),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n < 0) return AppStrings.t('enterValidPrice');
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(AppStrings.t('cancel'))),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(context, true);
              },
              child: Text(AppStrings.t('add')),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    await DatabaseHelper.instance.insertSupply(SupplyItem(
      name: nameController.text.trim(),
      quantity: int.parse(quantityController.text.trim()),
      category: category,
      estimatedPrice: double.parse(priceController.text.trim()),
    ));
    _loadData();
  }

  Future<void> _clearPurchased() async {
    if (_purchasedCount == 0) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(AppStrings.t('clearPurchasedTitle')),
        content: Text(AppStrings.confirmClearPurchased(_purchasedCount)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(AppStrings.t('cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppStrings.t('clear'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseHelper.instance.deletePurchasedSupplies();
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('supplies')),
        actions: [
          const LanguageToggleButton(),
          if (_purchasedCount > 0)
            TextButton.icon(
              onPressed: _clearPurchased,
              icon: const Icon(Icons.delete_sweep, color: Colors.white),
              label: Text(AppStrings.t('clearPurchased'), style: const TextStyle(color: Colors.white)),
            ),
        ],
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
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(children: [
                            Text(AppStrings.t('remainingToBuy')),
                            Text(AppStrings.itemsCount(_remainingCount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ]),
                          Column(children: [
                            Text(AppStrings.t('remainingCost')),
                            Text(formatPounds(_remainingTotal), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue)),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _items.isEmpty
                      ? Center(
                          child: Text(
                            AppStrings.t('emptySupplies'),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.builder(
                          itemCount: _items.length,
                          itemBuilder: (_, i) {
                            final item = _items[i];
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: ListTile(
                                leading: Checkbox(
                                  value: item.isPurchased,
                                  onChanged: (_) => _togglePurchased(item),
                                ),
                                title: Text(
                                  item.name,
                                  style: TextStyle(decoration: item.isPurchased ? TextDecoration.lineThrough : null),
                                ),
                                subtitle: Text(AppStrings.supplySubtitle(AppStrings.supplyCategoryDisplay(item.category), item.quantity)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(formatPounds(item.estimatedPrice * item.quantity), style: const TextStyle(fontWeight: FontWeight.bold)),
                                    IconButton(
                                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                                      onPressed: () async {
                                        await DatabaseHelper.instance.deleteSupply(item.id!);
                                        _loadData();
                                      },
                                    ),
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
        onPressed: _showAddDialog,
        tooltip: AppStrings.t('addItem'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
