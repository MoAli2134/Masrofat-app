// شاشة مستلزمات البيت: قائمة تسوق مقسمة إلى أقسام
// (فواكه، خضروات، لحوم، دواجن، ألبان وأجبان، مخبوزات، مشروبات، تنظيف، أخرى)
// كل قسم فيه قائمة عناصر جاهزة للاختيار منها، مع إمكانية إضافة
// عنصر جديد أو قسم جديد كامل. الإدخال الصوتي متاح لاسم العنصر.
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_toggle.dart';
import '../models/models.dart';
import '../models/supply_catalog.dart';
import '../screens/receipt_review_screen.dart';
import '../services/database_helper.dart';
import '../services/receipt_parser.dart';
import '../services/receipt_scan_service.dart';
import '../services/refresh_service.dart';
import '../widgets/rename_dialog.dart';
import '../widgets/voice_mic_button.dart';

class SuppliesScreen extends StatefulWidget {
  const SuppliesScreen({super.key});

  @override
  State<SuppliesScreen> createState() => _SuppliesScreenState();
}

class _SuppliesScreenState extends State<SuppliesScreen> {
  List<SupplyItem> _items = [];
  List<CustomSupplySection> _customSections = [];
  List<CustomSupplyItem> _customItems = [];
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
    final list = await DatabaseHelper.instance.getAllSupplies();
    final sections = await DatabaseHelper.instance.getAllCustomSupplySections();
    final customItems = await DatabaseHelper.instance.getAllCustomSupplyItems();
    final overrides = await DatabaseHelper.instance.getNameOverrides();
    if (!mounted) return;
    setState(() {
      _items = list;
      _customSections = sections;
      _customItems = customItems;
      _overrides = {
        for (final o in overrides) '${o.kind}:${o.key}': o,
      };
      _loading = false;
    });
  }

  /// تطبيع فئات قديمة لم تُهاجَر بعد (أمان إضافي)
  static String _normalizeCategory(String c) {
    if (c == 'أكل' || c == 'أخرى') return 'other';
    if (c == 'تنظيف') return 'cleaning';
    return c;
  }

  /// كل الأقسام بالترتيب: الجاهزة ثم المخصصة
  List<({String key, String Function() display})> get _allSections {
    final list = <({String key, String Function() display})>[
      for (final s in presetSupplySections)
        (
          key: s.key,
          display: () =>
              AppStrings.supplySectionDisplay(s.key, overrides: _overrides),
        ),
      for (final s in _customSections)
        (
          key: s.key,
          display: () => s.displayName(AppStrings.isArabic),
        ),
    ];
    return list;
  }

  String _sectionDisplay(String key) => AppStrings.supplySectionDisplay(key,
      customSections: _customSections, overrides: _overrides);

  /// الاسم الحالي لقسم باللغتين (جاهز مع تجاوز إعادة التسمية، أو مخصص)
  ({String ar, String en}) _sectionNames(String key) {
    final override = _overrides['section:$key'];
    if (override != null) return (ar: override.nameAr, en: override.nameEn);
    for (final s in presetSupplySections) {
      if (s.key == key) return (ar: s.ar, en: s.en);
    }
    for (final s in _customSections) {
      if (s.key == key) return (ar: s.nameAr, en: s.nameEn);
    }
    return (ar: key, en: key);
  }

  Future<void> _renameSection(String sectionKey) async {
    final names = _sectionNames(sectionKey);
    final custom = _customSections.where((s) => s.key == sectionKey).toList();
    final isCustom = custom.isNotEmpty;
    final renamed = await showRenameDialog(
      context,
      title: AppStrings.t('renameSection'),
      initialAr: names.ar,
      initialEn: names.en,
      showDelete: isCustom,
      showReset: !isCustom && _overrides.containsKey('section:$sectionKey'),
    );
    if (renamed == null) return;
    if (renamed.deleteRequested) {
      await _deleteSection(sectionKey);
      return;
    }
    if (renamed.resetRequested) {
      await DatabaseHelper.instance.deleteNameOverride('section', sectionKey);
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('nameReset'))),
      );
      return;
    }
    if (isCustom) {
      await DatabaseHelper.instance.updateCustomSupplySection(
        custom.first.copyWith(nameAr: renamed.ar, nameEn: renamed.en),
      );
    } else {
      await DatabaseHelper.instance.setNameOverride(NameOverride(
        kind: 'section',
        key: sectionKey,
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

  /// Deletes a custom section (with confirmation). Its supply items
  /// are reassigned to 'other' in the database, so none is lost.
  Future<void> _deleteSection(String sectionKey) async {
    final display = _sectionDisplay(sectionKey);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(AppStrings.t('deleteSection')),
        content: Text(AppStrings.t('confirmDeleteSection', {'name': display})),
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
    await DatabaseHelper.instance.deleteCustomSupplySection(sectionKey);
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.t('deleted'))),
    );
  }

  /// الاسم الحالي لعنصر جاهز أو مخصص باللغتين
  ({String ar, String en}) _presetItemNames(String sectionKey, String itemKey) {
    final override = _overrides['supply_item:$sectionKey:$itemKey'];
    if (override != null) return (ar: override.nameAr, en: override.nameEn);
    for (final s in presetSupplySections) {
      if (s.key != sectionKey) continue;
      for (final i in s.items) {
        if (i.key == itemKey) return (ar: i.ar, en: i.en);
      }
    }
    return (ar: itemKey, en: itemKey);
  }

  Future<void> _renameItem(
      ({
        String display,
        String sectionKey,
        String itemKey,
        int? customId,
        String ar,
        String en
      }) item) async {
    final isCustom = item.customId != null;
    final names = isCustom
        ? (ar: item.ar, en: item.en)
        : _presetItemNames(item.sectionKey, item.itemKey);
    final renamed = await showRenameDialog(
      context,
      title: AppStrings.t('renameItem'),
      initialAr: names.ar,
      initialEn: names.en,
      showDelete: isCustom,
      showReset: !isCustom &&
          _overrides
              .containsKey('supply_item:${item.sectionKey}:${item.itemKey}'),
    );
    if (renamed == null) return;
    if (renamed.deleteRequested) {
      await _deleteCustomItem(item);
      return;
    }
    if (renamed.resetRequested) {
      await DatabaseHelper.instance.deleteNameOverride(
          'supply_item', '${item.sectionKey}:${item.itemKey}');
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('nameReset'))),
      );
      return;
    }
    if (isCustom) {
      CustomSupplyItem? current;
      for (final i in _customItems) {
        if (i.id == item.customId) {
          current = i;
          break;
        }
      }
      if (current == null) return;
      await DatabaseHelper.instance.updateCustomSupplyItem(
        current.copyWith(nameAr: renamed.ar, nameEn: renamed.en),
      );
    } else {
      await DatabaseHelper.instance.setNameOverride(NameOverride(
        kind: 'supply_item',
        key: '${item.sectionKey}:${item.itemKey}',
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

  /// Deletes a custom pickable item (with confirmation).
  Future<void> _deleteCustomItem(
      ({
        String display,
        String sectionKey,
        String itemKey,
        int? customId,
        String ar,
        String en
      }) item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(AppStrings.t('deleteItem')),
        content:
            Text(AppStrings.t('confirmDeleteItem', {'name': item.display})),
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
    await DatabaseHelper.instance.deleteCustomSupplyItem(item.customId!);
    await _loadData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.t('deleted'))),
    );
  }

  List<SupplyItem> _itemsForSection(String key) {
    final knownKeys = _allSections.map((s) => s.key).toSet();
    return _items.where((i) {
      final category = _normalizeCategory(i.category);
      if (category == key) return true;
      // Fallback group: items whose section key is not in any known
      // section (e.g. a section deleted before reassignment existed)
      // are shown under "Other" instead of vanishing, while still
      // being counted in the remaining total.
      if (key == 'other' && !knownKeys.contains(category)) return true;
      return false;
    }).toList();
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

  /// عناصر القسم (جاهزة + مخصصة) بأسماء اللغة الحالية، مع هوية كل عنصر
  /// لإعادة التسمية: الجاهز يُعرَّف بمفتاحه، والمخصص برقم صفّه.
  List<
      ({
        String display,
        String sectionKey,
        String itemKey,
        int? customId,
        String ar,
        String en
      })> _pickableItemsForSection(String sectionKey) {
    final list = <({
      String display,
      String sectionKey,
      String itemKey,
      int? customId,
      String ar,
      String en
    })>[];
    for (final s in presetSupplySections) {
      if (s.key != sectionKey) continue;
      for (final i in s.items) {
        final renamed =
            AppStrings.presetItemName(sectionKey, i.key, overrides: _overrides);
        list.add((
          display: renamed.isNotEmpty ? renamed : i.name(AppStrings.isArabic),
          sectionKey: sectionKey,
          itemKey: i.key,
          customId: null,
          ar: i.ar,
          en: i.en,
        ));
      }
    }
    for (final i in _customItems.where((i) => i.sectionKey == sectionKey)) {
      list.add((
        display: i.displayName(AppStrings.isArabic),
        sectionKey: sectionKey,
        itemKey: '',
        customId: i.id,
        ar: i.nameAr,
        en: i.nameEn,
      ));
    }
    return list;
  }

  Future<void> _showAddCustomItemDialog(BuildContext parentContext,
      String sectionKey, void Function() onAdded) async {
    final arController = TextEditingController();
    final enController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: parentContext,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('addCustomItem')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: arController,
                  decoration:
                      InputDecoration(labelText: AppStrings.t('itemNameAr')),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? AppStrings.t('enterItemName')
                      : null,
                ),
                TextFormField(
                  controller: enController,
                  decoration:
                      InputDecoration(labelText: AppStrings.t('itemNameEn')),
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
    if (saved != true) return;
    await DatabaseHelper.instance.insertCustomSupplyItem(CustomSupplyItem(
      sectionKey: sectionKey,
      nameAr: arController.text.trim(),
      nameEn: enController.text.trim(),
    ));
    onAdded();
  }

  Future<String?> _showAddCustomSectionDialog(
      BuildContext parentContext) async {
    final arController = TextEditingController();
    final enController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: parentContext,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t('addCustomSection')),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: arController,
                  decoration:
                      InputDecoration(labelText: AppStrings.t('sectionNameAr')),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? AppStrings.t('enterSectionName')
                      : null,
                ),
                TextFormField(
                  controller: enController,
                  decoration:
                      InputDecoration(labelText: AppStrings.t('sectionNameEn')),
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
    await DatabaseHelper.instance.insertCustomSupplySection(
      CustomSupplySection(
        key: key,
        nameAr: arController.text.trim(),
        nameEn: enController.text.trim(),
      ),
    );
    return key;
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
        builder: (ctx, setDialogState) {
          Future<void> refreshCustom() async {
            final sections =
                await DatabaseHelper.instance.getAllCustomSupplySections();
            final items =
                await DatabaseHelper.instance.getAllCustomSupplyItems();
            final overrides = await DatabaseHelper.instance.getNameOverrides();
            setDialogState(() {
              _customSections = sections;
              _customItems = items;
              _overrides = {
                for (final o in overrides) '${o.kind}:${o.key}': o,
              };
            });
          }

          final pickable = _pickableItemsForSection(category);
          return AlertDialog(
            title: Text(AppStrings.t('addItem')),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: AppStrings.t('itemName'),
                        hintText: AppStrings.t('itemNameHint'),
                        suffixIcon: VoiceMicButton(controller: nameController),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? AppStrings.t('enterItemName')
                          : null,
                    ),
                    DropdownButtonFormField<String>(
                      value: category,
                      isExpanded: true,
                      decoration:
                          InputDecoration(labelText: AppStrings.t('section')),
                      items: _allSections
                          .map((s) => DropdownMenuItem(
                              value: s.key,
                              child: Text(s.display(),
                                  overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) => setDialogState(() => category = v!),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        icon: const Icon(Icons.edit, size: 18),
                        label: Text(AppStrings.t('renameSection')),
                        onPressed: () async {
                          await _renameSection(category);
                          await refreshCustom();
                          setDialogState(() {
                            // The section may have been deleted from the
                            // rename dialog; fall back to the first
                            // section so the dropdown never holds a
                            // value that no longer exists.
                            if (!_allSections.any((s) => s.key == category)) {
                              category = supplyCategories.first;
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(AppStrings.t('chooseFromList'),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    if (pickable.isEmpty)
                      Text(AppStrings.t('noItemsInSection'))
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: pickable
                            .map((item) => GestureDetector(
                                  onLongPress: () async {
                                    await _renameItem(item);
                                    await refreshCustom();
                                    setDialogState(() {});
                                  },
                                  child: ActionChip(
                                    label: Text(item.display),
                                    onPressed: () => setDialogState(() =>
                                        nameController.text = item.display),
                                  ),
                                ))
                            .toList(),
                      ),
                    if (pickable.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(AppStrings.t('renameHint'),
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ),
                    const SizedBox(height: 8),
                    // Wrap instead of Row: the two buttons together are
                    // wider than the dialog in both languages (Arabic
                    // labels are longer), so a Row cut the second button
                    // off at the screen edge. A Wrap drops it to a
                    // second line instead of overflowing.
                    Wrap(
                      spacing: 8,
                      runSpacing: 0,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(AppStrings.t('addCustomItem')),
                          onPressed: () async {
                            await _showAddCustomItemDialog(
                                ctx, category, () => refreshCustom());
                            await refreshCustom();
                          },
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.create_new_folder, size: 18),
                          label: Text(AppStrings.t('addCustomSection')),
                          onPressed: () async {
                            final newKey =
                                await _showAddCustomSectionDialog(ctx);
                            if (newKey != null) {
                              await refreshCustom();
                              setDialogState(() => category = newKey);
                            }
                          },
                        ),
                      ],
                    ),
                    TextFormField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      decoration:
                          InputDecoration(labelText: AppStrings.t('quantity')),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n < 1) {
                          return AppStrings.t('enterValidQuantity');
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: priceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                          labelText: AppStrings.t('estimatedPrice'),
                          prefixText: '£ '),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        if (n == null || n < 0) {
                          return AppStrings.t('enterValidPrice');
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
                child: Text(AppStrings.t('add')),
              ),
            ],
          );
        },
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

  /// مسح إيصال تسوق: اختيار المصدر (كاميرا / معرض)، ثم التعرف على
  /// النص وتحليله، ثم شاشة مراجعة قبل أي حفظ. لا يُحفظ شيء قبل
  /// أن يضغط المستخدم "حفظ العناصر" في شاشة المراجعة.
  Future<void> _scanReceipt() async {
    final fromCamera = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text(AppStrings.t('takePhoto')),
              onTap: () => Navigator.pop(ctx, true),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(AppStrings.t('chooseFromGallery')),
              onTap: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
      ),
    );
    if (fromCamera == null) return;
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Flexible(child: Text(AppStrings.t('scanningReceipt'))),
          ],
        ),
      ),
    );
    final result = await ReceiptScanService.instance
        .scan(fromCamera: fromCamera);
    if (!mounted) return;
    Navigator.pop(context); // إغلاق مؤشر التحميل
    if (!result.isOk) {
      final message = switch (result.error) {
        ReceiptScanError.permission =>
          AppStrings.t('scanPermissionDenied'),
        ReceiptScanError.noText => AppStrings.t('scanNoText'),
        _ => AppStrings.t('scanUnavailable'),
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }
    final parsed = parseReceiptLines(result.lines ?? const []);
    if (parsed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('noReceiptItems'))),
      );
      return;
    }
    final added = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptReviewScreen(items: parsed),
      ),
    );
    if (added != null && added > 0) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.scannedItemsAdded(added))),
      );
    }
  }

  Future<void> _clearPurchased() async {
    if (_purchasedCount == 0) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(AppStrings.t('clearPurchasedTitle')),
        content: Text(AppStrings.confirmClearPurchased(_purchasedCount)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppStrings.t('cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppStrings.t('clear'),
                style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseHelper.instance.deletePurchasedSupplies();
      _loadData();
    }
  }

  Widget _itemCard(SupplyItem item) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: Checkbox(
          value: item.isPurchased,
          onChanged: (_) => _togglePurchased(item),
        ),
        title: Text(
          item.name,
          style: TextStyle(
              decoration: item.isPurchased ? TextDecoration.lineThrough : null),
        ),
        subtitle: Text(AppStrings.supplySubtitle(
            _sectionDisplay(item.category), item.quantity)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(formatPounds(item.estimatedPrice * item.quantity),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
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
  }

  @override
  Widget build(BuildContext context) {
    // الأقسام التي فيها عناصر فعلاً، بالترتيب
    final sectionsWithItems =
        _allSections.where((s) => _itemsForSection(s.key).isNotEmpty).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('supplies')),
        actions: [
          IconButton(
            icon: const Icon(Icons.document_scanner),
            tooltip: AppStrings.t('scanReceipt'),
            onPressed: _scanReceipt,
          ),
          const LanguageToggleButton(),
          if (_purchasedCount > 0)
            IconButton(
              onPressed: _clearPurchased,
              tooltip: AppStrings.t('clearPurchased'),
              icon: Icon(Icons.delete_sweep,
                  color: Theme.of(context).colorScheme.onSurface),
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
                        children: [
                          Expanded(
                            child: Column(children: [
                              Text(AppStrings.t('remainingToBuy'),
                                  textAlign: TextAlign.center),
                              Text(AppStrings.itemsCount(_remainingCount),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                            ]),
                          ),
                          Expanded(
                            child: Column(children: [
                              Text(AppStrings.t('remainingCost'),
                                  textAlign: TextAlign.center),
                              Text(formatPounds(_remainingTotal),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.blue)),
                            ]),
                          ),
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
                          itemCount: sectionsWithItems.length,
                          itemBuilder: (_, si) {
                            final section = sectionsWithItems[si];
                            final sectionItems = _itemsForSection(section.key);
                            // كل قسم قابل للطي: ضغطة على العنوان تُظهر
                            // العناصر، وضغطة أخرى تُخفيها. الأقسام تبدأ
                            // مفتوحة، وحالتها محفوظة بمفتاح القسم فلا
                            // تتغير عند إعادة تحميل البيانات.
                            return ExpansionTile(
                              key: ValueKey('section_${section.key}'),
                              initiallyExpanded: true,
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${section.display()} (${sectionItems.length})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 18),
                                    tooltip: AppStrings.t('renameSection'),
                                    onPressed: () =>
                                        _renameSection(section.key),
                                  ),
                                  // Custom sections can be deleted;
                                  // preset sections cannot.
                                  if (_customSections
                                      .any((s) => s.key == section.key))
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          size: 18, color: Colors.red),
                                      tooltip:
                                          AppStrings.t('deleteSection'),
                                      onPressed: () =>
                                          _deleteSection(section.key),
                                    ),
                                ],
                              ),
                              children:
                                  sectionItems.map(_itemCard).toList(),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fabSupplies',
        onPressed: _showAddDialog,
        tooltip: AppStrings.t('addItem'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
