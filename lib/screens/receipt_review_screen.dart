// شاشة مراجعة إيصال ممسوح قبل الحفظ.
// تعرض العناصر المستخرجة من الإيصال: كل صف فيه اسم قابل للتعديل،
// وقسم منسدل، وسعر قابل للتعديل، وخانة اختيار للتضمين أو الاستبعاد.
// لا يُحفظ أي شيء قبل الضغط على "حفظ العناصر"؛ الإلغاء يتجاهل كل شيء.
// العناصر المحفوظة تُسجَّل كمستلزمات مشتراة (تم شراؤها فعلاً) بأسعارها
// الفعلية، ولا تُنشَأ أي مصروفات منها (حتى لا يتكرر حساب الإنفاق).
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../models/supply_catalog.dart';
import '../services/database_helper.dart';
import '../services/receipt_parser.dart';

class ReceiptReviewScreen extends StatefulWidget {
  final List<ParsedReceiptItem> items;

  const ReceiptReviewScreen({super.key, required this.items});

  @override
  State<ReceiptReviewScreen> createState() => _ReceiptReviewScreenState();
}

class _ReceiptReviewScreenState extends State<ReceiptReviewScreen> {
  late final List<ParsedReceiptItem> _items;
  List<CustomSupplySection> _customSections = [];
  Map<String, NameOverride> _overrides = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _items = widget.items;
    _loadSections();
  }

  Future<void> _loadSections() async {
    final sections = await DatabaseHelper.instance.getAllCustomSupplySections();
    final overrides = await DatabaseHelper.instance.getNameOverrides();
    if (!mounted) return;
    setState(() {
      _customSections = sections;
      _overrides = {
        for (final o in overrides) '${o.kind}:${o.key}': o,
      };
    });
  }

  List<({String key, String display})> get _allSections {
    return [
      for (final s in presetSupplySections)
        (
          key: s.key,
          display: AppStrings.supplySectionDisplay(s.key,
              overrides: _overrides),
        ),
      for (final s in _customSections)
        (key: s.key, display: s.displayName(AppStrings.isArabic)),
    ];
  }

  double get _checkedTotal {
    double total = 0;
    for (final item in _items) {
      if (item.included) total += item.price;
    }
    return total;
  }

  int get _checkedCount => _items.where((i) => i.included).length;

  Future<void> _save() async {
    if (_saving) return;
    // تحقق يدوي: كل عنصر مشمول يجب أن يكون له اسم وسعر صحيح.
    for (final item in _items) {
      if (!item.included) continue;
      if (item.name.trim().isEmpty || item.price <= 0) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.t('enterValidPrice'))),
        );
        return;
      }
    }
    setState(() => _saving = true);
    var count = 0;
    try {
      for (final item in _items) {
        if (!item.included) continue;
        await DatabaseHelper.instance.insertSupply(SupplyItem(
          name: item.name.trim(),
          quantity: 1,
          category: item.sectionKey,
          estimatedPrice: item.price,
          isPurchased: true,
        ));
        count++;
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
    Navigator.pop(context, count);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('reviewReceipt')),
      ),
      body: _items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AppStrings.t('noReceiptItems'),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    AppStrings.t('reviewReceiptHint'),
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (_, index) {
                      final item = _items[index];
                      return _ReviewItemRow(
                        key: ValueKey('receipt_item_$index'),
                        item: item,
                        sections: _allSections,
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
                              formatPounds(_checkedTotal),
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
                                onPressed: _saving
                                    ? null
                                    : () => Navigator.pop(context, 0),
                                child: Text(AppStrings.t('cancel')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: (_saving || _checkedCount == 0)
                                    ? null
                                    : _save,
                                child: Text(AppStrings.t('saveItems')),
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

/// صف عنصر واحد في المراجعة: خانة اختيار + اسم قابل للتعديل،
/// ثم قسم منسدل + سعر قابل للتعديل. العنصر غير المطابق يُعلَّم
/// للمراجعة (قسم 'other' مع تنبيه).
class _ReviewItemRow extends StatefulWidget {
  final ParsedReceiptItem item;
  final List<({String key, String display})> sections;
  final VoidCallback onChanged;

  const _ReviewItemRow({
    super.key,
    required this.item,
    required this.sections,
    required this.onChanged,
  });

  @override
  State<_ReviewItemRow> createState() => _ReviewItemRowState();
}

class _ReviewItemRowState extends State<_ReviewItemRow> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item.name);
    _priceController = TextEditingController(
        text: widget.item.price.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(
                  value: item.included,
                  onChanged: (v) {
                    setState(() => item.included = v ?? true);
                    widget.onChanged();
                  },
                ),
                Expanded(
                  child: TextFormField(
                    controller: _nameController,
                    decoration:
                        InputDecoration(labelText: AppStrings.t('itemName')),
                    onChanged: (v) {
                      item.name = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: item.sectionKey,
                    isExpanded: true,
                    decoration:
                        InputDecoration(labelText: AppStrings.t('section')),
                    items: widget.sections
                        .map((s) => DropdownMenuItem(
                            value: s.key,
                            child: Text(s.display,
                                overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => item.sectionKey = v);
                      widget.onChanged();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: TextFormField(
                    controller: _priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: AppStrings.t('amount'),
                      prefixText: '£ ',
                    ),
                    onChanged: (v) {
                      item.price = double.tryParse(v.trim()) ?? 0;
                      widget.onChanged();
                    },
                  ),
                ),
              ],
            ),
            if (!item.matched)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber,
                        size: 16, color: Colors.orange),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        AppStrings.t('checkItem'),
                        style: const TextStyle(color: Colors.orange),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
