// تحليل سطور إيصال تسوق بريطاني (بالإنجليزية) إلى عناصر بأسعارها.
// منطق خالص بدون أي اعتماد على المنصة، ليكون قابلاً للاختبار.
// سطور الإيصالات تبدو مثل: "BANANAS 1.20" أو "MILK 2L £1.85".
import '../models/supply_catalog.dart';

/// عنصر واحد مستخرج من إيصال.
class ParsedReceiptItem {
  /// الاسم كما سيُحفظ (بصيغة مقروءة، أول حرف كبير).
  String name;

  /// السعر بالجنيه الإسترليني.
  double price;

  /// مفتاح القسم ('fruits' ... 'other').
  String sectionKey;

  /// هل طابق الاسم عنصراً جاهزاً في القائمة؟
  bool matched;

  /// هل يشمله الحفظ في شاشة المراجعة؟
  bool included;

  ParsedReceiptItem({
    required this.name,
    required this.price,
    this.sectionKey = 'other',
    this.matched = false,
    this.included = true,
  });
}

/// كلمات تدل على أن السطر ليس عنصراً يُشترى (إجماليات، دفع، ضرائب...).
const List<String> _skipKeywords = [
  'total',
  'subtotal',
  'sub total',
  'balance',
  'amount due',
  'vat',
  'change',
  'cash',
  'card',
  'visa',
  'mastercard',
  'amex',
  'payment',
  'tender',
  'items sold',
  'receipt',
  'tax invoice',
  'thank you',
  'loyalty',
  'clubcard',
  'nectar',
  'points',
  'savings',
  'coupon',
  'offer',
  'discount',
  'refund',
  'void',
];

/// السعر في نهاية السطر، مع £ اختيارية وعلامة ضريبة اختيارية بعدها
/// (بعض الإيصالات تطبع "MILK 1.10 A").
/// يقبل "1.20" و"£1.85" و"1,234.56".
final RegExp _trailingPrice =
    RegExp(r'£?\s*(\d{1,3}(?:,\d{3})*[.,]\d{2})\s*[A-Za-z]?\s*$');

/// بادئة كمية في بداية السطر: "2 X BANANAS 2.40" أو "2x MILK 2.20".
final RegExp _leadingQuantity = RegExp(r'^\s*\d+\s*[xX]\s+');

/// لاحقة مقاس في نهاية الاسم: "2L" أو "500G" أو "1KG" أو "4PK".
final RegExp _trailingSize =
    RegExp(r'\s+\d+(?:\.\d+)?\s*(?:kg|g|l|ml|cl|pk|pack)\s*$',
        caseSensitive: false);

/// يحوّل "BANANAS" إلى "Bananas" و"CHICKEN BREAST" إلى "Chicken Breast".
String _titleCase(String text) {
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words
      .map((w) {
        if (w.isEmpty) return w;
        // Keep tokens that are already mixed (e.g. "2L") as-is.
        if (RegExp(r'\d').hasMatch(w)) return w;
        return w[0].toUpperCase() + w.substring(1).toLowerCase();
      })
      .join(' ');
}

/// صيغة الجمع الشائعة لاسم ينتهي بـ y: "strawberry" → "strawberries".
String _pluralY(String word) {
  if (word.endsWith('y') && word.length > 1) {
    return '${word.substring(0, word.length - 1)}ies';
  }
  return word;
}

/// يطابق اسم عنصر (بالإنجليزية) مع قسم جاهز في القائمة.
/// يعيد مفتاح القسم، أو 'other' عند عدم المطابقة.
/// يُفضَّل أطول تطابق (مثلاً "chicken breast" قبل "chicken").
String matchReceiptSection(String name) {
  final normalized = name.toLowerCase();
  String? bestSection;
  var bestLength = 0;
  for (final section in presetSupplySections) {
    for (final item in section.items) {
      final en = item.en.toLowerCase();
      final forms = <String>{
        en,
        // "potatoes" تحتوي على "potato"؛ "peaches" على "peach".
        if (en.endsWith('s') && !en.endsWith('ss'))
          en.substring(0, en.length - 1),
        _pluralY(en),
      };
      for (final form in forms) {
        if (form.isEmpty) continue;
        if (normalized.contains(form) && form.length > bestLength) {
          bestLength = form.length;
          bestSection = section.key;
        }
      }
    }
  }
  return bestSection ?? 'other';
}

/// يحلل سطور نص إيصال إلى عناصر (الاسم، السعر، القسم).
/// يتجاهل الإجماليات والضرائب وطرق الدفع والسطور بلا سعر.
List<ParsedReceiptItem> parseReceiptLines(List<String> lines) {
  final items = <ParsedReceiptItem>[];
  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    final lower = line.toLowerCase();
    if (_skipKeywords.any((k) => lower.contains(k))) continue;

    final priceMatch = _trailingPrice.firstMatch(line);
    if (priceMatch == null) continue;
    final priceText = priceMatch.group(1)!.replaceAll(',', '');
    final price = double.tryParse(priceText);
    if (price == null || price <= 0 || price > 500) continue;

    // الاسم هو ما قبل السعر.
    var name = line.substring(0, priceMatch.start).trim();
    name = name.replaceAll(_leadingQuantity, '').trim();
    name = name.replaceAll(_trailingSize, '').trim();
    // إزالة علامات الترقيم من الطرفين فقط.
    name = name.replaceAll(RegExp(r'^[^A-Za-z0-9]+|[^A-Za-z0-9]+$'), '');
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (name.length < 2) continue;
    // سطر رقمي فقط أو كمية فقط، لا اسم فيه.
    if (RegExp(r'^[\d\s.,xX]+$').hasMatch(name)) continue;

    final section = matchReceiptSection(name);
    items.add(ParsedReceiptItem(
      name: _titleCase(name),
      price: price,
      sectionKey: section,
      matched: section != 'other',
    ));
  }
  return items;
}
