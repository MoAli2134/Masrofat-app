// تحليل الأوامر الصوتية من الصفحة الرئيسية إلى أوامر تنفيذية.
// منطق خالص بدون أي اعتماد على المنصة، ليكون قابلاً للاختبار.
// أمثلة: "فاتورة كهربا ١٠٠ باوند" → فاتورة كهرباء بمبلغ 100،
// "ضيف تفاح" → إضافة تفاح إلى قسم الفواكه.
//
// حدود معروفة (موثقة هنا عمداً):
// * أمر واحد = فاتورة واحدة أو عنصر واحد؛ لا يدعم أمرين في جملة واحدة.
// * المبالغ بالأرقام (غربية أو عربية مشرقية) أو بكلمات الأعداد حتى
//   999,999؛ لا يدعم "مليون" ولا الكسور بالكلمات ("مئة ونص").
// * يوم الاستحقاق بالأرقام فقط ("يوم 15" / "day 15").
// * العناصر غير المعروفة تُقبل في قسم "أخرى" فقط عند وجود فعل
//   إضافة صريح ("ضيف شوكولاتة")؛ نص بلا فعل وبلا مطابقة
//   ("مرحبا") يُرفض كأمر غير مفهوم.
// * لا يدعم أوامر المصروفات ("صرفت 50 باوند") ولا الحذف أو التعديل.
import '../models/supply_catalog.dart';

/// أمر صوتي محلَّل.
abstract class VoiceCommand {
  const VoiceCommand();
}

/// إضافة فاتورة إلى قسم الفواتير.
class AddBillCommand extends VoiceCommand {
  /// مفتاح نوع الفاتورة ('electricity' ... 'other').
  final String billType;

  /// الاسم العربي الذي سيُحفظ (قابل للتعديل في شاشة التأكيد).
  final String billName;

  /// المبلغ بالجنيه الإسترليني.
  final double amount;

  /// يوم الاستحقاق في الشهر (1-31).
  final int dueDay;

  const AddBillCommand({
    required this.billType,
    required this.billName,
    required this.amount,
    required this.dueDay,
  });
}

/// إضافة عنصر إلى قائمة المستلزمات (غير مشترى، بلا سعر).
class AddSupplyCommand extends VoiceCommand {
  /// الاسم كما سيُحفظ.
  final String itemName;

  /// مفتاح القسم ('fruits' ... 'other').
  final String sectionKey;

  /// الكمية.
  final int quantity;

  /// هل طابق العنصر عنصراً جاهزاً في القائمة؟
  final bool matched;

  const AddSupplyCommand({
    required this.itemName,
    required this.sectionKey,
    this.quantity = 1,
    this.matched = false,
  });
}

/// تعذّر فهم الأمر.
class UnknownCommand extends VoiceCommand {
  final String transcript;

  const UnknownCommand(this.transcript);
}

// ---------- تطبيع النص ----------

/// أرقام عربية مشرقية (٠-٩) وشرقية (۰-۹) → أرقام غربية.
String _normalizeDigits(String text) {
  const eastern = '٠١٢٣٤٥٦٧٨٩';
  const extended = '۰۱۲۳۴۵۶۷۸۹';
  final buffer = StringBuffer();
  for (final ch in text.runes) {
    final c = String.fromCharCode(ch);
    final i = eastern.indexOf(c);
    if (i >= 0) {
      buffer.write(i);
      continue;
    }
    final j = extended.indexOf(c);
    if (j >= 0) {
      buffer.write(j);
      continue;
    }
    buffer.write(c);
  }
  return buffer.toString();
}

/// توحيد الحروف العربية للمطابقة: أ/إ/آ → ا، ة → ه، ى → ي،
/// مع إزالة التشكيل والتطويل. لا يُستخدم للنص المعروض، بل للمطابقة فقط.
String _normalizeArabic(String text) {
  var out = text;
  out = out.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
  out = out.replaceAll('ة', 'ه');
  out = out.replaceAll('ى', 'ي');
  // تشكيل (ً ٌ ٍ َ ُ ِ ّ ْ) وتطويل (ـ).
  out = out.replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '');
  return out;
}

/// النص بعد التطبيع للمطابقة: أرقام غربية، حروف موحدة، أحرف
/// إنجليزية صغيرة، علامات ترقيم محولة إلى مسافات، مسافات مضغوطة،
/// مع مسافة في الطرفين لتسهيل مطابقة الكلمات الكاملة.
String _normalizeForMatching(String text) {
  var out = _normalizeDigits(text);
  out = _normalizeArabic(out);
  out = out.toLowerCase();
  out = out.replaceAll('£', ' ');
  // تُحفَظ النقطة والفاصلة حتى لا ينكسر المبلغ العشري ("99.50")
  // وفاصل الآلاف ("1,000") أثناء إزالة علامات الترقيم الأخرى.
  out = out.replaceAll(RegExp(r'[^\w\s\u0600-\u06FF.,]'), ' ');
  out = out.replaceAll(RegExp(r'\s+'), ' ').trim();
  return ' $out ';
}

/// هل تظهر [word] ككلمة كاملة داخل [padded] (النص المبطَّن)؟
bool _containsWord(String padded, String word) =>
    padded.contains(' $word ');

/// يزيل تطابقاً كاملاً لـ [pattern] من [padded] ويعيد النص الناتج.
String _removeMatch(String padded, RegExpMatch match) =>
    '${padded.substring(0, match.start)} ${padded.substring(match.end)}'
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

// ---------- كلمات الأعداد ----------

/// كلمات الأعداد العربية (بعد التطبيع) والإنجليزية → قيمتها.
/// القيم >= 100 مضاعِفات (مئة/ألف) تُضرب في ما قبلها.
const Map<String, double> _numberWords = {
  // عربي: آحاد
  'واحد': 1, 'واحده': 1, 'احد': 1,
  'اثنان': 2, 'اثنين': 2, 'اثنا': 2, 'اثنتان': 2, 'اثنتين': 2,
  'ثلاثه': 3, 'اربعه': 4, 'خمسه': 5, 'سته': 6, 'سبعه': 7,
  'ثمانيه': 8, 'تسعه': 9,
  // عربي: عشرات (العشرة تُجمع مع الآحاد: "خمسة عشر" = 5 + 10)
  'عشره': 10, 'عشر': 10,
  'عشرون': 20, 'عشرين': 20,
  'ثلاثون': 30, 'ثلاثين': 30,
  'اربعون': 40, 'اربعين': 40,
  'خمسون': 50, 'خمسين': 50,
  'ستون': 60, 'ستين': 60,
  'سبعون': 70, 'سبعين': 70,
  'ثمانون': 80, 'ثمانين': 80,
  'تسعون': 90, 'تسعين': 90,
  // عربي: مئات
  'مئه': 100, 'مائه': 100, 'ميه': 100,
  'مئتان': 200, 'مئتين': 200, 'ميتين': 200,
  'ثلاثمئه': 300, 'ثلاثمائه': 300, 'تلتميه': 300,
  'اربعمئه': 400, 'اربعمائه': 400,
  'خمسمئه': 500, 'خمسمائه': 500,
  'ستمئه': 600, 'ستمائه': 600,
  'سبعمئه': 700, 'سبعمائه': 700,
  'ثمانمئه': 800, 'ثمانمائه': 800,
  'تسعمئه': 900, 'تسعمائه': 900,
  // عربي: آلاف
  'الف': 1000, 'الفان': 2000, 'الفين': 2000, 'الاف': 1000,
  // إنجليزي
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6,
  'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
  'eleven': 11, 'twelve': 12, 'thirteen': 13, 'fourteen': 14,
  'fifteen': 15, 'sixteen': 16, 'seventeen': 17, 'eighteen': 18,
  'nineteen': 19,
  'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50, 'sixty': 60,
  'seventy': 70, 'eighty': 80, 'ninety': 90,
  'hundred': 100, 'thousand': 1000,
};

/// كلمات ربط بين أجزاء العدد تُتجاهل داخل سلسلة عددية.
const Set<String> _numberJoiners = {'و', 'and'};

/// يفكك بادئة "و" الملتصقة بكلمة عددية ("وخمسين" → "خمسين").
/// لا يمس "واحد" لأن "احد" ليست كلمة عددية وحدها في هذا السياق
/// (بل هي جزء من "أحد عشر" وتُعالج كما هي).
String _stripLeadingWaw(String token) {
  if (token.length > 1 &&
      token.startsWith('و') &&
      _numberWords.containsKey(token.substring(1))) {
    return token.substring(1);
  }
  return token;
}

/// يجمع قيم كلمات عددية متتابعة: المضاعِف (مئة/ألف) يُضرب في
/// ما قبله، وما عداه يُجمع. مثال: [100, 50] → 150،
/// [1, 100, 50] → 150، [2, 1000, 5, 100] → 2500.
double _combineNumberWords(List<double> values) {
  var total = 0.0;
  var current = 0.0;
  for (final v in values) {
    if (v >= 1000) {
      if (current == 0) current = 1;
      total += current * v;
      current = 0;
    } else if (v >= 100) {
      if (current == 0) current = 1;
      current *= v;
    } else {
      current += v;
    }
  }
  return total + current;
}

/// يبحث عن أطول سلسلة متتابعة من كلمات الأعداد في [tokens]
/// ويعيد قيمتها، أو null عند عدم وجود أي كلمة عددية.
double? _parseNumberWordRun(List<String> tokens) {
  var bestStart = -1;
  var bestLength = 0;
  var i = 0;
  while (i < tokens.length) {
    final token = _stripLeadingWaw(tokens[i]);
    if (_numberWords.containsKey(token)) {
      var j = i;
      var length = 0;
      while (j < tokens.length) {
        final t = _stripLeadingWaw(tokens[j]);
        if (_numberWords.containsKey(t)) {
          length++;
          j++;
        } else if (_numberJoiners.contains(t)) {
          j++;
        } else {
          break;
        }
      }
      if (length > bestLength) {
        bestLength = length;
        bestStart = i;
      }
      i = j;
    } else {
      i++;
    }
  }
  if (bestStart < 0) return null;
  final values = <double>[];
  for (var k = bestStart; k < tokens.length; k++) {
    final t = _stripLeadingWaw(tokens[k]);
    final v = _numberWords[t];
    if (v != null) {
      values.add(v);
    } else if (_numberJoiners.contains(t)) {
      continue;
    } else {
      break;
    }
  }
  return _combineNumberWords(values);
}

// ---------- أنواع الفواتير ----------

/// كلمات تدل على نوع فاتورة (بعد التطبيع)، مرتبة بالأطول أولاً
/// عند المطابقة حتى يفوز "ضريبة المجلس" على "ضريبة".
/// تُطابَق ككلمات كاملة، فـ "نت" وحدها تعني الإنترنت ولا تطابق
/// داخل كلمة أخرى.
const Map<String, List<String>> _billTypeKeywords = {
  'electricity': [
    'الكهرباء', 'الكهربا', 'كهرباء', 'كهربا',
    'electricity', 'electric', 'energy', 'power',
  ],
  'water': ['الماء', 'المياه', 'ماء', 'مياه', 'ميه', 'water'],
  'gas': ['الغاز', 'غاز', 'gas'],
  'rent': ['الايجار', 'ايجار', 'rent'],
  'council_tax': ['ضريبه المجلس', 'ضريبه', 'المجلس', 'council tax', 'council'],
  'internet': ['الانترنت', 'انترنت', 'نت', 'internet', 'broadband', 'wifi'],
  'phone': [
    'الهاتف', 'هاتف', 'التليفون', 'تليفون', 'الموبايل', 'موبايل',
    'الجوال', 'جوال', 'phone', 'mobile',
  ],
  'insurance': ['التامين', 'تامين', 'insurance'],
  'tv_licence': [
    'رخصه التلفاز', 'التلفاز', 'تلفاز', 'التلفزيون', 'تلفزيون',
    'tv licence', 'tv license', 'television', 'tv',
  ],
};

/// الاسم العربي الذي يُحفظ كاسم للفاتورة حسب نوعها.
/// (مكرر هنا عمداً حتى يبقى المحلل منطقاً خالصاً بلا اعتماد
/// على خدمة اللغة؛ القيم نفسها المعروضة في AppStrings.)
const Map<String, String> _billTypeArName = {
  'water': 'ماء',
  'electricity': 'كهرباء',
  'gas': 'غاز',
  'rent': 'إيجار',
  'council_tax': 'ضريبة المجلس',
  'internet': 'إنترنت',
  'phone': 'هاتف',
  'insurance': 'تأمين',
  'tv_licence': 'رخصة التلفاز',
  'other': 'فاتورة',
};

/// يطابق نوع فاتورة في النص المبطَّن، أو null عند عدم وجوده.
/// يُفضَّل أطول تطابق (مثلاً "ضريبة المجلس" قبل "ضريبة").
String? _matchBillType(String padded) {
  String? bestType;
  var bestLength = 0;
  _billTypeKeywords.forEach((type, keywords) {
    for (final keyword in keywords) {
      if (keyword.length > bestLength &&
          _containsWord(padded, keyword)) {
        bestLength = keyword.length;
        bestType = type;
      }
    }
  });
  return bestType;
}

/// يستخرج يوم الاستحقاق ("يوم 15" / "day 15" / "on the 15th")
/// ويعيد (اليوم، النص بعد حذف عبارة اليوم)؛ اليوم null إن لم يوجد.
/// يُحذف اليوم من النص حتى لا يُخلَط بالمبلغ.
({int? day, String rest}) _extractDueDay(String padded) {
  final patterns = [
    RegExp(r'يوم\s+(\d{1,2})'),
    RegExp(r'\bday\s+(\d{1,2})\b'),
    RegExp(r'\bdue\s+(?:on\s+)?(?:the\s+)?(\d{1,2})\b'),
    RegExp(r'\bon\s+the\s+(\d{1,2})(?:st|nd|rd|th)?\b'),
  ];
  for (final pattern in patterns) {
    final match = pattern.firstMatch(padded);
    if (match == null) continue;
    final day = int.tryParse(match.group(1)!);
    if (day == null || day < 1 || day > 31) continue;
    return (day: day, rest: _removeMatch(padded, match));
  }
  return (day: null, rest: padded);
}

/// يستخرج المبلغ من النص المبطَّن: أرقام أولاً، ثم كلمات أعداد.
/// يعيد null عند عدم وجود مبلغ.
double? _extractAmount(String padded) {
  // أرقام، مع فواصل آلاف اختيارية وكسور عشرية اختيارية.
  final digitMatch =
      RegExp(r'\d[\d,]*(?:\.\d+)?').firstMatch(padded);
  if (digitMatch != null) {
    final value =
        double.tryParse(digitMatch.group(0)!.replaceAll(',', ''));
    if (value != null && value > 0) return value;
  }
  final tokens = padded.trim().split(RegExp(r'\s+'));
  final wordsValue = _parseNumberWordRun(tokens);
  if (wordsValue != null && wordsValue > 0) return wordsValue;
  return null;
}

// ---------- المستلزمات ----------

/// أفعال إضافة تُحذف من بداية الأمر أو أي موضع فيه.
const Set<String> _addVerbs = {
  'ضيف', 'ضيفي', 'اضف', 'أضف', 'زيد', 'زود', 'حط', 'اشتري',
  'add', 'buy', 'get', 'bring',
};

/// كلمات حشو تُحذف من أمر الإضافة.
const Set<String> _supplyFillers = {
  'من فضلك', 'please', 'للقائمه', 'الي القائمه',
  'to the list', 'to shopping list', 'shopping list',
  'قائمه المشتريات', 'قائمه التسوق',
};

/// صيغة الجمع الشائعة لاسم ينتهي بـ y: "strawberry" → "strawberries".
String _pluralY(String word) {
  if (word.endsWith('y') && word.length > 1) {
    return '${word.substring(0, word.length - 1)}ies';
  }
  return word;
}

/// نتيجة مطابقة عنصر مع القائمة الجاهزة.
class _SupplyMatch {
  final String name;
  final String sectionKey;

  const _SupplyMatch(this.name, this.sectionKey);
}

/// يطابق نصاً مع عنصر جاهز في القائمة (عربي أو إنجليزي).
/// يُفضَّل أطول تطابق (مثلاً "صدر دجاج" قبل "دجاج"،
/// و"chicken breast" قبل "chicken"). الصيغ القصيرة (أقل من
/// 4 أحرف، مثل "tea") تُطابَق ككلمات كاملة فقط حتى لا تطابق
/// داخل كلمة أخرى (مثل "tea" داخل "steak").
_SupplyMatch? _matchSupplyItem(String padded) {
  _SupplyMatch? best;
  var bestLength = 0;
  for (final section in presetSupplySections) {
    for (final item in section.items) {
      final ar = _normalizeForMatching(item.ar).trim();
      final en = item.en.toLowerCase();
      final forms = <({String text, String name})>{
        (text: ar, name: item.ar),
        (text: en, name: _titleCase(en)),
        if (en.endsWith('s') && !en.endsWith('ss'))
          (text: en.substring(0, en.length - 1), name: _titleCase(en)),
        (text: _pluralY(en), name: _titleCase(en)),
      };
      for (final form in forms) {
        if (form.text.isEmpty || form.text.length <= bestLength) {
          continue;
        }
        final hit = form.text.length >= 4
            ? padded.contains(form.text)
            : _containsWord(padded, form.text);
        if (hit) {
          bestLength = form.text.length;
          best = _SupplyMatch(form.name, section.key);
        }
      }
    }
  }
  return best;
}

/// يحوّل "chicken breast" إلى "Chicken Breast".
String _titleCase(String text) {
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words
      .map((w) => w.isEmpty
          ? w
          : w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');
}

/// كلمات عملة تُحذف من اسم العنصر إن وُجدت في آخره.
const Set<String> _currencyWords = {
  'باوند', 'جنيه', 'استرليني', 'pounds', 'pound', 'gbp',
};

/// ينظف نص العنصر بعد حذف الأفعال: يحذف الكمية البادئة
/// وكلمات العملة وعلامات الترقيم.
String _cleanSupplyText(String padded) {
  var out = padded.trim();
  // حذف كمية بادئة بالأرقام ("3 تفاح").
  out = out.replaceFirst(RegExp(r'^\d+\s+'), '');
  // حذف كلمات العملة من الطرفين.
  for (final word in _currencyWords) {
    out = out.replaceAll(RegExp('^${RegExp.escape(word)}\\s+'), '');
    out = out.replaceAll(RegExp('\\s+${RegExp.escape(word)}\$'), '');
  }
  return out.trim();
}

/// يستخرج كمية بادئة من نص الأمر ("ضيف 3 تفاح" / "add two apples")
/// ويعيد (الكمية، النص بعد حذفها). الكمية الافتراضية 1.
({int quantity, String rest}) _extractLeadingQuantity(String padded) {
  final trimmed = padded.trim();
  final digitMatch = RegExp(r'^(\d+)\s+').firstMatch(trimmed);
  if (digitMatch != null) {
    final qty = int.tryParse(digitMatch.group(1)!);
    if (qty != null && qty >= 1 && qty <= 99) {
      return (
        quantity: qty,
        rest: ' ${trimmed.substring(digitMatch.end).trim()} ',
      );
    }
  }
  final tokens = trimmed.split(RegExp(r'\s+'));
  final first = _stripLeadingWaw(tokens.first);
  final wordValue = _numberWords[first];
  if (wordValue != null) {
    final qty = wordValue.toInt();
    if (qty >= 1 && qty <= 99 && wordValue == qty.toDouble()) {
      return (
        quantity: qty,
        rest: ' ${tokens.skip(1).join(' ').trim()} ',
      );
    }
  }
  return (quantity: 1, rest: padded);
}

/// يستخرج كمية لاحقة ("تفاح 3" / "apples two") ويعيد (الكمية، النص بعد حذفها).
({int quantity, String rest}) _extractTrailingQuantity(String cleaned) {
  final digitMatch = RegExp(r'\s+(\d+)$').firstMatch(cleaned);
  if (digitMatch != null) {
    final qty = int.tryParse(digitMatch.group(1)!);
    if (qty != null && qty >= 1 && qty <= 99) {
      return (
        quantity: qty,
        rest: cleaned.substring(0, digitMatch.start).trim(),
      );
    }
  }
  final tokens = cleaned.split(RegExp(r'\s+'));
  final last = _stripLeadingWaw(tokens.last);
  final wordValue = _numberWords[last];
  if (wordValue != null) {
    final qty = wordValue.toInt();
    if (qty >= 1 && qty <= 99 && wordValue == qty.toDouble()) {
      return (
        quantity: qty,
        rest: tokens.sublist(0, tokens.length - 1).join(' ').trim(),
      );
    }
  }
  return (quantity: 1, rest: cleaned);
}

// ---------- التحليل الرئيسي ----------

/// يحلل نصاً منقولاً صوتياً إلى أمر تنفيذي:
/// فاتورة أو إضافة عنصر مستلزمات، أو [UnknownCommand].
VoiceCommand parseVoiceCommand(String transcript) {
  final today = DateTime.now().day;
  final raw = transcript.trim();
  if (raw.isEmpty) return UnknownCommand(transcript);
  final padded = _normalizeForMatching(raw);

  // --- الفواتير: نوع فاتورة أو كلمة "فاتورة"/"bill" مع مبلغ ---
  final billType = _matchBillType(padded);
  final mentionsBill = billType != null ||
      _containsWord(padded, 'فاتوره') ||
      _containsWord(padded, 'bill');
  if (mentionsBill) {
    final due = _extractDueDay(padded);
    final amount = _extractAmount(due.rest);
    if (amount == null) return UnknownCommand(transcript);
    final type = billType ?? 'other';
    return AddBillCommand(
      billType: type,
      billName: _billTypeArName[type]!,
      amount: amount,
      dueDay: due.day ?? today,
    );
  }

  // --- المستلزمات: حذف أفعال الإضافة والحشو، ثم المطابقة ---
  var working = padded;
  var hadVerb = false;
  for (final verb in _addVerbs) {
    if (_containsWord(working, verb)) hadVerb = true;
    working = working.replaceAll(' $verb ', ' ');
  }
  for (final filler in _supplyFillers) {
    working = working.replaceAll(' $filler ', ' ');
  }
  working = working.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (working.isEmpty) return UnknownCommand(transcript);

  final qty = _extractLeadingQuantity(' $working ');
  var quantity = qty.quantity;
  var cleaned = _cleanSupplyText(qty.rest);
  if (cleaned.isEmpty) return UnknownCommand(transcript);
  if (quantity == 1) {
    final trailing = _extractTrailingQuantity(cleaned);
    quantity = trailing.quantity;
    cleaned = trailing.rest;
  }
  if (cleaned.isEmpty) return UnknownCommand(transcript);
  // أرقام متبقية في الاسم (مثل "صرفت 50 باوند") تعني أن الأمر
  // ليس اسم عنصر، فلا يُضاف كعنصر.
  if (RegExp(r'\d').hasMatch(cleaned)) return UnknownCommand(transcript);

  final match = _matchSupplyItem(' $cleaned ');
  if (match != null) {
    return AddSupplyCommand(
      itemName: match.name,
      sectionKey: match.sectionKey,
      quantity: quantity,
      matched: true,
    );
  }

  // عنصر غير معروف: يُقبل فقط عند وجود فعل إضافة صريح
  // ("ضيف شوكولاتة")؛ نص بلا فعل وبلا مطابقة ("مرحبا")
  // يُرفض كأمر غير مفهوم. يُضاف إلى قسم "أخرى" مع بقاء
  // الاسم قابلاً للتعديل في شاشة التأكيد، كما في مراجعة الإيصالات.
  if (!hadVerb) return UnknownCommand(transcript);
  final isArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(cleaned);
  return AddSupplyCommand(
    itemName: isArabic ? cleaned : _titleCase(cleaned),
    sectionKey: 'other',
    quantity: quantity,
    matched: false,
  );
}
