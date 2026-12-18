// تحليل كشوف حساب بنكية (CSV من Lloyds أو غيره، ونص PDF مستخرج
// من كشف Lloyds) وتحويلها إلى معاملات إنفاق جاهزة للمراجعة.
//
// قواعد ثابتة:
// * المبالغ الخارجة (Debit / Money out) فقط تصبح مصروفات؛
//   المبالغ الداخلة (Credit / Money in) تُعدّ ولا تُستورد.
// * لا يُحفظ شيء هنا — هذا منطق نقي، والحفظ بعد مراجعة المستخدم.
// * منع التكرار واعٍ بالعدد (multiset): بصمة المعاملة هي
//   التاريخ + المبلغ + الوصف المُطبَّع، لكن معاملتين متطابقتين
//   في اليوم نفسه (رحلة باص ذهاباً وإياباً بنفس الأجرة مثلاً)
//   مشروعتان. لذلك تُقارن أعداد مرات الظهور: إذا كان في قاعدة
//   البيانات نسخة واحدة من البصمة وفي الملف نسختان، فالأولى
//   مكررة والثانية جديدة. إعادة استيراد الملف نفسه تجعل كل
//   شيء مكرراً، ونفس الأجرة في يوم آخر بصمة مختلفة تماماً.
// * المصروفات المدخلة يدوياً بلا بصمة ولا تؤثر في العدّ.
/// مصدر كشف الحساب، يُحفظ مع كل معاملة مستوردة.
class BankStatementSource {
  static const String lloydsCsv = 'lloyds_csv';
  static const String genericCsv = 'generic_csv';
  static const String lloydsPdf = 'lloyds_pdf';
}

/// خطأ تحليل واضح بدل الانهيار: رمز يحوَّل إلى رسالة للمستخدم.
/// يحمل تشخيصاً آمناً للمشاركة متى توفر.
class BankStatementParseException implements Exception {
  /// 'empty' | 'noText' | 'unrecognised'
  final String code;
  final BankImportDiagnostic? diagnostic;
  const BankStatementParseException(this.code, {this.diagnostic});

  @override
  String toString() => 'BankStatementParseException($code)';
}

/// تشخيص آمن للمشاركة يرافق كل نتيجة أو خطأ تحليل: أعداد فقط،
/// وأول الأسطر المستخرجة مع إخفاء كل رقم بنقطة، حتى يستطيع
/// المستخدم تصويره وإرساله دون كشف بياناته. الإخفاء يحدث هنا
/// عند الإنشاء داخل المحلّل، فلا يحمل أي كائن لاحق نص كشف
/// غير مخفي أبداً.
class BankImportDiagnostic {
  /// 'PDF' أو 'CSV'.
  final String fileType;

  /// عدد الأسطر غير الفارغة المستخرجة من الملف.
  final int extractedLineCount;

  /// أسطر بدت كمعاملات لكن تعذّر تحليلها.
  final int unparsedCount;

  /// معاملات واردة (Money in) وُجدت وتُتجاهل عند الاستيراد.
  final int creditCount;

  /// معاملات إنفاق وُجدت.
  final int spendingCount;

  /// هل أُعيد بناء المعاملات من أعمدة الكشف (استخراج عمودي)؟
  final bool usedColumnFallback;

  /// أول 15 سطراً مستخرجاً، كل رقم فيها مستبدل بنقطة.
  final List<String> maskedSampleLines;

  const BankImportDiagnostic({
    required this.fileType,
    required this.extractedLineCount,
    required this.unparsedCount,
    required this.creditCount,
    required this.spendingCount,
    required this.usedColumnFallback,
    required this.maskedSampleLines,
  });
}

/// إخفاء كل رقم (لاتيني أو عربي مشرقي) بنقطة. يغطي المبالغ
/// والتواريخ ورقم الحساب وكود الفرز معاً، فلا يبقى في السطر
/// إلا الحروف وعلامات الترقيم وبنية التنسيق.
String maskStatementDigits(String line) =>
    line.replaceAll(RegExp(r'[0-9٠-٩]'), '•');

/// أول 15 سطراً غير فارغ، مقصوصة الطول ومخفية الأرقام.
List<String> _maskedSample(List<String> nonEmptyLines) => [
      for (final line in nonEmptyLines.take(15))
        maskStatementDigits(
          line.length > 140 ? '${line.substring(0, 140)}…' : line,
        ),
    ];

BankImportDiagnostic _buildDiagnostic({
  required String fileType,
  required List<String> nonEmptyLines,
  required int unparsed,
  required int credits,
  required int spending,
  bool usedColumnFallback = false,
}) =>
    BankImportDiagnostic(
      fileType: fileType,
      extractedLineCount: nonEmptyLines.length,
      unparsedCount: unparsed,
      creditCount: credits,
      spendingCount: spending,
      usedColumnFallback: usedColumnFallback,
      maskedSampleLines: _maskedSample(nonEmptyLines),
    );

/// معاملة إنفاق واحدة مستخرجة من كشف حساب، جاهزة للمراجعة.
class BankStatementTransaction {
  final DateTime date;
  final String description;

  /// مبلغ الإنفاق، موجب دائماً.
  final double amount;

  /// نوع المعاملة كما في الكشف إن وُجد (DD, VIS, FPI...).
  final String type;

  /// فئة المصروف المخزنة (قيمة عربية من expenseCategories).
  String category;

  /// مصدر الكشف (lloyds_csv / generic_csv / lloyds_pdf).
  final String source;

  /// بصمة منع التكرار (بدون المصدر، حتى يعمل منع التكرار
  /// حتى لو استُوردت الفترة نفسها مرة PDF ومرة CSV).
  final String fingerprint;

  /// هل تُضمَّن عند الحفظ؟ المكررة تُستبعد افتراضياً.
  bool included;

  /// هل وُجدت نسخ سابقة منها بعدد يغطي هذه النسخة؟
  bool isDuplicate;

  BankStatementTransaction({
    required this.date,
    required this.description,
    required this.amount,
    this.type = '',
    required this.category,
    required this.source,
    required this.fingerprint,
    this.included = true,
    this.isDuplicate = false,
  });
}

/// نتيجة تحليل كشف حساب كامل.
class BankStatementParseResult {
  /// معاملات الإنفاق فقط (المبالغ الخارجة)، بترتيب ظهورها في الملف.
  final List<BankStatementTransaction> transactions;

  /// عدد المبالغ الداخلة التي تم تجاهلها (رواتب وتحويلات واردة).
  final int creditCount;
  final double creditTotal;

  /// صفوف/أسطر بدت كمعاملات لكن تعذّر تحليلها (تُعدّ ولا تُخفى).
  final int malformedCount;

  final String source;

  /// تشخيص آمن للمشاركة (أعداد وأسطر مخفية الأرقام)، يعرضه
  /// التطبيق عند الفشل ومن شاشة المراجعة.
  final BankImportDiagnostic? diagnostic;

  const BankStatementParseResult({
    required this.transactions,
    required this.creditCount,
    required this.creditTotal,
    required this.malformedCount,
    required this.source,
    this.diagnostic,
  });

  /// هل جاءت المعاملات من إعادة البناء العمودي لا من الأسطر؟
  bool get usedColumnFallback => diagnostic?.usedColumnFallback ?? false;

  int get duplicateCount => transactions.where((t) => t.isDuplicate).length;
  int get includedCount => transactions.where((t) => t.included).length;
  double get includedTotal => transactions
      .where((t) => t.included)
      .fold(0.0, (sum, t) => sum + t.amount);
}

// ---------------------------------------------------------------------------
// التطبيع والبصمة والتصنيف
// ---------------------------------------------------------------------------

/// رموز نوع المعاملة في بداية الوصف (DD, VIS...) تُحذف من
/// الوصف المُطبَّع حتى تتطابق بصمة المعاملة نفسها بين PDF وCSV
/// حتى لو ظهر الرمز في أحدهما دون الآخر.
const Set<String> _typeTokens = {
  'DD',
  'VIS',
  'DEB',
  'CPT',
  'CHQ',
  'SO',
  'FPO',
  'FPI',
  'TFR',
  'BGC',
  'CR',
  'DR',
  'POS',
  'ATM',
  'DPC',
  'PAY',
  'BP',
};

/// وصف مُطبَّع للبصمة والمطابقة: حروف كبيرة، بلا علامات ترقيم،
/// مسافات موحّدة، وبلا رموز نوع المعاملة في البداية.
String normalizeBankDescription(String description) {
  var text = description.toUpperCase();
  text = text.replaceAll(RegExp(r'[^A-Z0-9]+'), ' ').trim();
  var tokens = text.split(' ').where((t) => t.isNotEmpty).toList();
  while (tokens.length > 1 && _typeTokens.contains(tokens.first)) {
    tokens = tokens.sublist(1);
  }
  return tokens.join(' ');
}

/// بصمة ثابتة لمعاملة: التاريخ + المبلغ بالبنسات + الوصف المُطبَّع.
/// تُستخدم مع عدّ مرات الظهور، لا كفحص وجود بسيط.
String bankTransactionFingerprint({
  required DateTime date,
  required double amount,
  required String description,
}) {
  final pence = (amount * 100).round();
  final day = '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
  final raw = '$day|$pence|${normalizeBankDescription(description)}';
  // بصمتا FNV-1a ببذرتين مختلفتين (64 بت فعلياً) حتى لا نحتاج
  // مكتبة تشفير إضافية؛ البصمة لمنع التكرار فقط لا للأمان.
  int hash(int seed) {
    var h = seed;
    for (final unit in raw.codeUnits) {
      h ^= unit;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  final a = hash(0x811C9DC5).toRadixString(16).padLeft(8, '0');
  final b = hash(0x9E3779B1).toRadixString(16).padLeft(8, '0');
  return '$a$b';
}

/// منع تكرار واعٍ بالعدد: [existingCounts] هو عدد نسخ كل بصمة
/// المستوردة سابقاً. أول نسخ بعدد الموجود تُعلَّم مكررة وتُستبعد
/// افتراضياً، وأي نسخ beyond ذلك جديدة ومضمّنة — فمعاملتان
/// متطابقتان في اليوم نفسه (باص ذهاباً وإياباً) تُستوردان كلتاهما
/// أول مرة، وإعادة استيراد الملف نفسه تجعل كل شيء مكرراً.
void markBankStatementDuplicates(
  List<BankStatementTransaction> transactions,
  Map<String, int> existingCounts,
) {
  final remaining = Map<String, int>.from(existingCounts);
  for (final t in transactions) {
    final left = remaining[t.fingerprint] ?? 0;
    if (left > 0) {
      t.isDuplicate = true;
      t.included = false;
      remaining[t.fingerprint] = left - 1;
    } else {
      t.isDuplicate = false;
      t.included = true;
    }
  }
}

/// كلمات مفتاحية لكل فئة مصروف (القيم العربية المخزنة نفسها).
/// الترتيب مهم: الأخصّ أولاً (UBER EATS قبل UBER مثلاً).
const List<({String category, List<String> keywords})> _categoryRules = [
  (
    category: 'أكل وشرب',
    keywords: [
      'UBER EATS',
      'DELIVEROO',
      'JUST EAT',
      'MCDONALD',
      'KFC',
      'BURGER KING',
      'GREGGS',
      'COSTA COFFEE',
      'STARBUCKS',
      'CAFFE NERO',
      'PRET',
      'SUBWAY',
      'DOMINOS',
      'PIZZA HUT',
      'NANDOS',
      'WAGAMAMA',
      'RESTAURANT',
      'CAFE',
      'TAKEAWAY',
      'BAKERY',
      'KEBAB',
      'CHIPPY',
    ],
  ),
  (
    category: 'تسوق',
    keywords: [
      'TESCO',
      'SAINSBURY',
      'ASDA',
      'ALDI',
      'LIDL',
      'MORRISONS',
      'WAITROSE',
      'CO OP',
      'COOP',
      'ICELAND',
      'FARMFOODS',
      'POUNDLAND',
      'B AND M',
      'B M',
      'HOME BARGAINS',
      'WILKO',
      'ARGOS',
      'AMAZON',
      'EBAY',
      'IKEA',
      'B Q',
      'SCREWFIX',
      'TOOLSTATION',
      'PRIMARK',
      'NEXT',
      'MARKS SPENCER',
      'M S',
      'JOHN LEWIS',
      'CURRYS',
      'BOOTS',
      'SUPERDRUG',
      'HERON FOODS',
      'FULTON',
      'SPAR',
      'NISA',
      'COSTCUTTER',
    ],
  ),
  (
    category: 'فواتير',
    keywords: [
      'BRITISH GAS',
      'OCTOPUS ENERGY',
      'EDF ENERGY',
      'EON NEXT',
      'E ON',
      'OVO ENERGY',
      'SCOTTISH POWER',
      'UTILITA',
      'UNITED UTILITIES',
      'SEVERN TRENT',
      'THAMES WATER',
      'NORTHUMBRIAN WATER',
      'YORKSHIRE WATER',
      'ANGLIAN WATER',
      'WATER',
      'COUNCIL TAX',
      'VIRGIN MEDIA',
      'SKY',
      'BT GROUP',
      'BROADBAND',
      'VODAFONE',
      'EE LIMITED',
      'O2',
      'THREE',
      'TV LICENCE',
      'TV LICENSE',
      'INSURANCE',
      'NETFLIX',
      'SPOTIFY',
      'DISNEY',
      'AMAZON PRIME',
      'APPLE COM BILL',
      'GOOGLE PLAY',
      'GYM',
      'PURE GYM',
      'THE GYM',
    ],
  ),
  (
    category: 'إيجار',
    keywords: [
      'RENT',
      'LANDLORD',
      'ESTATE AGENT',
      'LETTING',
      'OPENRENT',
      'HOUSING ASSOCIATION',
    ],
  ),
  (
    category: 'مواصلات',
    keywords: [
      'TFL',
      'TRANSPORT FOR LONDON',
      'TRAINLINE',
      'NATIONAL RAIL',
      'AVANTI',
      'NORTHERN RAIL',
      'TRANSPENNINE',
      'STAGECOACH',
      'ARRIVA',
      'FIRST BUS',
      'GO NORTH',
      'BUS',
      'UBER',
      'BOLT',
      'TAXI',
      'CAB',
      'PETROL',
      'SHELL',
      'ESSO',
      'TEXACO',
      'FUEL',
      'PARKING',
      'NCP',
      'DVLA',
      'HALFORDS',
      'KWIK FIT',
      'MOT',
    ],
  ),
  (
    category: 'صحة',
    keywords: [
      'PHARMACY',
      'CHEMIST',
      'NHS',
      'DENTAL',
      'DENTIST',
      'OPTICIAN',
      'SPECSAVERS',
      'VISION EXPRESS',
      'HOSPITAL',
      'CLINIC',
      'DOCTOR',
      'MEDICAL',
    ],
  ),
];

bool _containsPhrase(String normalized, String phrase) {
  final pattern = RegExp(
    r'(^| )' + RegExp.escape(phrase) + r'( |$)',
  );
  if (pattern.hasMatch(normalized)) return true;
  // صيغ جمع/ملكية مثل SAINSBURYS وMCDONALDS: كلمة تبدأ
  // بالكلمة المفتاحية الطويلة بما يكفي حتى لا تلتقط كلمات أخرى.
  if (!phrase.contains(' ') && phrase.length >= 6) {
    return normalized.split(' ').any((token) => token.startsWith(phrase));
  }
  return false;
}

/// تصنيف تلقائي لوصف معاملة بنكية إلى فئة مصروف موجودة.
/// غير المطابق يذهب إلى 'أخرى' ويغيّره المستخدم في المراجعة.
String categorizeBankDescription(String description) {
  final normalized = normalizeBankDescription(description);
  if (normalized.isEmpty) return 'أخرى';
  for (final rule in _categoryRules) {
    for (final keyword in rule.keywords) {
      if (_containsPhrase(normalized, keyword)) return rule.category;
    }
  }
  return 'أخرى';
}

// ---------------------------------------------------------------------------
// أدوات مشتركة: التواريخ والمبالغ
// ---------------------------------------------------------------------------

const Map<String, int> _monthNames = {
  'JAN': 1,
  'JANUARY': 1,
  'FEB': 2,
  'FEBRUARY': 2,
  'MAR': 3,
  'MARCH': 3,
  'APR': 4,
  'APRIL': 4,
  'MAY': 5,
  'JUN': 6,
  'JUNE': 6,
  'JUL': 7,
  'JULY': 7,
  'AUG': 8,
  'AUGUST': 8,
  'SEP': 9,
  'SEPT': 9,
  'SEPTEMBER': 9,
  'OCT': 10,
  'OCTOBER': 10,
  'NOV': 11,
  'NOVEMBER': 11,
  'DEC': 12,
  'DECEMBER': 12,
};

DateTime? _validDate(int year, int month, int day) {
  // سنة خارج نطاق معقول تعني أن الرقم لم يكن سنة أصلاً
  // (رقم متجر مثلاً التُقط كسنة)، فلا نخمّن تاريخاً.
  if (year < 1990 || year > 2100) return null;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}

/// تحليل تاريخ بصيغ الكشوف الشائعة:
/// DD/MM/YYYY وDD-MM-YYYY وDD.MM.YYYY وDD/MM/YY وYYYY-MM-DD
/// وDD MMM YYYY وDD MMM YY وDD MMM (بلا سنة، تستخدم
/// [fallbackYear] مع تعديل ديسمبر/يناير مقابل [statementEnd]
/// إن وُجد) وMMM DD, YYYY وMMM DD، مع لاحقة ترتيبية اختيارية
/// (18th Dec 2026).
DateTime? parseBankDate(
  String text, {
  int? fallbackYear,
  DateTime? statementEnd,
}) {
  final value = text
      .trim()
      .toUpperCase()
      .replaceAll(',', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  var m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(value);
  if (m != null) {
    return _validDate(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
  }
  m = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{2,4})$').firstMatch(value);
  if (m != null) {
    var year = int.parse(m.group(3)!);
    if (year < 100) year += 2000;
    return _validDate(year, int.parse(m.group(2)!), int.parse(m.group(1)!));
  }

  DateTime? monthNameDate(int day, String monthName, String? yearText) {
    final month = _monthNames[monthName];
    if (month == null) return null;
    if (yearText != null) {
      var year = int.parse(yearText);
      if (year < 100) year += 2000;
      return _validDate(year, month, day);
    }
    var year = statementEnd?.year ?? fallbackYear ?? DateTime.now().year;
    if (statementEnd != null && month > statementEnd.month) year--;
    return _validDate(year, month, day);
  }

  m = RegExp(r'^(\d{1,2})(?:ST|ND|RD|TH)?\s+([A-Z]+)(?:\s+(\d{2,4}))?$')
      .firstMatch(value);
  if (m != null) {
    return monthNameDate(int.parse(m.group(1)!), m.group(2)!, m.group(3));
  }
  m = RegExp(r'^([A-Z]+)\s+(\d{1,2})(?:ST|ND|RD|TH)?(?:\s+(\d{2,4}))?$')
      .firstMatch(value);
  if (m != null) {
    return monthNameDate(int.parse(m.group(2)!), m.group(1)!, m.group(3));
  }
  return null;
}

/// تحليل مبلغ بصيغ الكشوف: £ ملتصقة أو منفصلة (£2.00 و£ 2.00)،
/// فواصل آلاف، أقواس للسالب ((2.00) و(£2.00))، لاحقة CR/DR
/// ملتصقة أو منفصلة (2.00DR و2.00 DR)، وسالب في النهاية (2.00-).
double? parseBankAmount(String text) {
  // إزالة £ والمسافات أولاً حتى تعمل بقية الفحوص على صورة واحدة.
  var value =
      text.trim().toUpperCase().replaceAll('£', '').replaceAll(' ', '');
  if (value.isEmpty) return null;
  var negative = false;
  if (value.startsWith('(') && value.endsWith(')')) {
    negative = true;
    value = value.substring(1, value.length - 1);
  }
  if (value.endsWith('CR')) {
    value = value.substring(0, value.length - 2);
  } else if (value.endsWith('DR')) {
    negative = true;
    value = value.substring(0, value.length - 2);
  }
  if (value.endsWith('-')) {
    negative = true;
    value = value.substring(0, value.length - 1);
  }
  value = value.replaceAll(',', '');
  if (value.startsWith('+')) value = value.substring(1);
  if (value.startsWith('-')) {
    negative = true;
    value = value.substring(1);
  }
  final parsed = double.tryParse(value);
  if (parsed == null) return null;
  return negative ? -parsed : parsed;
}

BankStatementTransaction _makeTransaction({
  required DateTime date,
  required String description,
  required double amount,
  required String type,
  required String source,
}) {
  final cleanDescription = description.replaceAll(RegExp(r'\s+'), ' ').trim();
  return BankStatementTransaction(
    date: date,
    description: cleanDescription,
    amount: amount,
    type: type,
    category: categorizeBankDescription(cleanDescription),
    source: source,
    fingerprint: bankTransactionFingerprint(
      date: date,
      amount: amount,
      description: cleanDescription,
    ),
  );
}

// ---------------------------------------------------------------------------
// CSV
// ---------------------------------------------------------------------------

/// تقسيم CSV إلى صفوف مع احترام الحقول المقتبسة (فواصل وأسطر
/// داخل الاقتباس واقتباس مزدوج مهرب "").
List<List<String>> _parseCsvRows(String content, String delimiter) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var i = 0;
  final text = content.replaceFirst('\ufeff', '');

  void endField() {
    row.add(field.toString());
    field.clear();
  }

  void endRow() {
    endField();
    rows.add(row);
    row = <String>[];
  }

  while (i < text.length) {
    final ch = text[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        inQuotes = false;
        i++;
        continue;
      }
      field.write(ch);
      i++;
      continue;
    }
    if (ch == '"') {
      inQuotes = true;
      i++;
      continue;
    }
    if (ch == delimiter) {
      endField();
      i++;
      continue;
    }
    if (ch == '\r') {
      if (i + 1 < text.length && text[i + 1] == '\n') i++;
      endRow();
      i++;
      continue;
    }
    if (ch == '\n') {
      endRow();
      i++;
      continue;
    }
    field.write(ch);
    i++;
  }
  if (field.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

String _normalizeHeader(String cell) =>
    cell.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

int _findColumn(List<String> headers, List<String> names) {
  for (final name in names) {
    final index = headers.indexOf(name);
    if (index >= 0) return index;
  }
  return -1;
}

/// تحليل كشف CSV: صيغة Lloyds الرسمية أولاً، وصيغة عامة
/// (تاريخ + وصف + مبلغ) كبديل لبنوك أخرى.
BankStatementParseResult parseBankStatementCsv(String content) {
  final nonEmptyLines = content
      .replaceFirst('\ufeff', '')
      .split(RegExp(r'\r?\n'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (content.trim().isEmpty) {
    throw BankStatementParseException(
      'empty',
      diagnostic: _buildDiagnostic(
        fileType: 'CSV',
        nonEmptyLines: nonEmptyLines,
        unparsed: 0,
        credits: 0,
        spending: 0,
      ),
    );
  }
  // اختيار الفاصل من أول سطر غير فارغ (فاصلة أو فاصلة منقوطة).
  final firstLine = content
      .split(RegExp(r'\r?\n'))
      .firstWhere((l) => l.trim().isNotEmpty, orElse: () => '');
  final delimiter =
      ';'.allMatches(firstLine).length > ','.allMatches(firstLine).length
          ? ';'
          : ',';
  final rows = _parseCsvRows(content, delimiter);

  // البحث عن صف الترويسة في أول الصفوف.
  var headerIndex = -1;
  var dateCol = -1;
  var descCol = -1;
  var debitCol = -1;
  var creditCol = -1;
  var amountCol = -1;
  var typeCol = -1;
  var isLloyds = false;

  for (var r = 0; r < rows.length && r < 25; r++) {
    final headers = rows[r].map(_normalizeHeader).toList();
    final d = _findColumn(
        headers, ['transactiondate', 'date', 'posteddate', 'valuedate']);
    final desc = _findColumn(headers, [
      'transactiondescription',
      'description',
      'details',
      'narrative',
      'merchant',
      'name',
    ]);
    final debit = _findColumn(headers, [
      'debitamount',
      'debit',
      'moneyout',
      'paidout',
      'withdrawal',
      'withdrawals',
    ]);
    final credit = _findColumn(headers, [
      'creditamount',
      'credit',
      'moneyin',
      'paidin',
      'deposit',
      'deposits',
    ]);
    final amount =
        _findColumn(headers, ['amount', 'value', 'transactionamount']);
    if (d < 0 || desc < 0) continue;
    if (debit < 0 && credit < 0 && amount < 0) continue;
    headerIndex = r;
    dateCol = d;
    descCol = desc;
    debitCol = debit;
    creditCol = credit;
    amountCol = amount;
    typeCol = _findColumn(headers, ['transactiontype', 'type']);
    isLloyds = headers.contains('sortcode') &&
        headers.contains('accountnumber') &&
        debit >= 0 &&
        credit >= 0;
    break;
  }
  if (headerIndex < 0) {
    throw BankStatementParseException(
      'unrecognised',
      diagnostic: _buildDiagnostic(
        fileType: 'CSV',
        nonEmptyLines: nonEmptyLines,
        unparsed: 0,
        credits: 0,
        spending: 0,
      ),
    );
  }

  final source =
      isLloyds ? BankStatementSource.lloydsCsv : BankStatementSource.genericCsv;
  final transactions = <BankStatementTransaction>[];
  var creditCount = 0;
  var creditTotal = 0.0;
  var malformedCount = 0;

  String cell(List<String> row, int index) =>
      index >= 0 && index < row.length ? row[index].trim() : '';

  for (var r = headerIndex + 1; r < rows.length; r++) {
    final row = rows[r];
    if (row.every((c) => c.trim().isEmpty)) continue;
    final date = parseBankDate(cell(row, dateCol));
    final description =
        cell(row, descCol).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (date == null || description.isEmpty) {
      malformedCount++;
      continue;
    }
    final type = cell(row, typeCol);

    if (debitCol >= 0 || creditCol >= 0) {
      final debitText = cell(row, debitCol);
      final creditText = cell(row, creditCol);
      final debit = debitText.isEmpty ? null : parseBankAmount(debitText);
      final credit = creditText.isEmpty ? null : parseBankAmount(creditText);
      if ((debitText.isNotEmpty && debit == null) ||
          (creditText.isNotEmpty && credit == null)) {
        malformedCount++;
        continue;
      }
      final debitValue = debit?.abs() ?? 0;
      final creditValue = credit?.abs() ?? 0;
      if (debitValue > 0 && creditValue > 0) {
        malformedCount++;
        continue;
      }
      if (debitValue > 0) {
        transactions.add(_makeTransaction(
          date: date,
          description: description,
          amount: debitValue,
          type: type,
          source: source,
        ));
      } else if (creditValue > 0) {
        creditCount++;
        creditTotal += creditValue;
      } else {
        malformedCount++;
      }
      continue;
    }

    // صيغة عامة بمبلغ واحد موقّع، مع نوع معاملة اختياري.
    final amount = parseBankAmount(cell(row, amountCol));
    if (amount == null || amount == 0) {
      malformedCount++;
      continue;
    }
    final typeUpper = type.toUpperCase();
    final typeIsDebit = typeUpper.contains('DEBIT') ||
        typeUpper.contains('WITHDRAW') ||
        typeUpper.contains('PAYMENT') ||
        typeUpper.contains('PURCHASE') ||
        typeUpper == 'OUT';
    final typeIsCredit = typeUpper.contains('CREDIT') ||
        typeUpper.contains('DEPOSIT') ||
        typeUpper.contains('REFUND') ||
        typeUpper == 'IN';
    if (amount < 0 || (amount > 0 && typeIsDebit && !typeIsCredit)) {
      transactions.add(_makeTransaction(
        date: date,
        description: description,
        amount: amount.abs(),
        type: type,
        source: source,
      ));
    } else {
      creditCount++;
      creditTotal += amount.abs();
    }
  }

  return BankStatementParseResult(
    transactions: transactions,
    creditCount: creditCount,
    creditTotal: creditTotal,
    malformedCount: malformedCount,
    source: source,
    diagnostic: _buildDiagnostic(
      fileType: 'CSV',
      nonEmptyLines: nonEmptyLines,
      unparsed: malformedCount,
      credits: creditCount,
      spending: transactions.length,
    ),
  );
}

// ---------------------------------------------------------------------------
// PDF (نص مستخرج من كشف Lloyds)
// ---------------------------------------------------------------------------

/// سطر معاملة خام قبل تحديد الاتجاه (خارج/داخل) بحساب الرصيد.
class _PdfRawEntry {
  final DateTime date;
  String description;
  List<double> amounts;
  final List<String> amountSuffixes;
  final int lineIndex;

  _PdfRawEntry({
    required this.date,
    required this.description,
    required this.amounts,
    required this.amountSuffixes,
    required this.lineIndex,
  });
}

final RegExp _pdfDateAtStart = RegExp(
  r'^(\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}'
  r'|\d{4}-\d{1,2}-\d{1,2}'
  r'|\d{1,2}(?:ST|ND|RD|TH)?\s+(?:JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|SEPT|OCT|NOV|DEC)[A-Z]*(?:\s+\d{2,4})?'
  r'|(?:JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|SEPT|OCT|NOV|DEC)[A-Z]*\s+\d{1,2}(?:ST|ND|RD|TH)?(?:,?\s+\d{2,4})?'
  r')\b\s*(.*)$',
  caseSensitive: false,
);

/// تاريخ في أي موضع من السطر (لإعادة البناء العمودي).
final RegExp _pdfDateToken = RegExp(
  r'\b(?:\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}'
  r'|\d{4}-\d{1,2}-\d{1,2}'
  r'|\d{1,2}(?:ST|ND|RD|TH)?\s+(?:JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|SEPT|OCT|NOV|DEC)[A-Z]*(?:\s+\d{2,4})?'
  r'|(?:JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|SEPT|OCT|NOV|DEC)[A-Z]*\s+\d{1,2}(?:ST|ND|RD|TH)?(?:,?\s+\d{2,4})?'
  r')\b',
  caseSensitive: false,
);

final RegExp _pdfAmountToken = RegExp(
  r'\(?-?£?\s?\d{1,3}(?:,\d{3})*(?:\.\d{2})\)?-?(?:\s?(?:CR|DR))?'
  r'|-?£?\s?\d+\.\d{2}-?(?:\s?(?:CR|DR))?',
  caseSensitive: false,
);

/// مبلغ بكسرين عشريين حتماً (لإعادة البناء العمودي، حتى لا
/// تُلتقط أرقام مرجعية أو سنوات كمبالغ).
final RegExp _pdfAmountTokenStrict = RegExp(
  r'\(?-?£?\s?\d{1,3}(?:,\d{3})*\.\d{2}\)?-?(?:\s?(?:CR|DR))?'
  r'|-?£?\s?\d+\.\d{2}-?(?:\s?(?:CR|DR))?',
  caseSensitive: false,
);

bool _isPdfFurniture(String line) {
  final upper = line.toUpperCase();
  if (upper.isEmpty) return true;
  const fragments = [
    'LLOYDS BANK',
    'LLOYDS TSB',
    'STATEMENT',
    'SORT CODE',
    'ACCOUNT NUMBER',
    'ACCOUNT NO',
    'IBAN',
    'BIC',
    'MONEY OUT',
    'MONEY IN',
    'DATE DESCRIPTION',
    'TRANSACTION DESCRIPTION',
    'TOTAL MONEY',
    'TOTAL PAID',
    'TOTAL RECEIVED',
    'PAGE ',
    'YOUR ACCOUNT',
    'CUSTOMER SERVICE',
    'REGISTERED OFFICE',
    'AUTHORISED BY',
    'REGULATED BY',
    'FINANCIAL CONDUCT',
    'PLEASE CHECK',
    'IF YOU THINK',
  ];
  for (final fragment in fragments) {
    if (upper.contains(fragment)) {
      // سطر ترويسة الأعمدة وحده أثاث؛ لكن معاملة فيها كلمة
      // STATEMENT ضمن وصفها تبقى معاملة إن بدأت بتاريخ.
      if (_pdfDateAtStart.hasMatch(line)) return false;
      return true;
    }
  }
  if (RegExp(r'^\d+\s+OF\s+\d+$').hasMatch(upper)) return true;
  if (RegExp(r'^PAGE\s+\d+').hasMatch(upper)) return true;
  return false;
}

/// استخراج المبالغ في نهاية السطر (حتى 3) وبقية النص قبلها.
/// يعيد (الوصف، المبالغ، لواحق CR/DR لكل مبلغ).
(String, List<double>, List<String>) _splitTrailingAmounts(String text) {
  final amounts = <double>[];
  final suffixes = <String>[];
  var rest = text.trim();
  while (amounts.length < 3) {
    // آخر مبلغ في نهاية النص الحالي.
    final matches = _pdfAmountToken.allMatches(rest).toList();
    if (matches.isEmpty) break;
    final last = matches.last;
    // يجب أن يكون المبلغ في نهاية السطر فعلاً (لا نص بعده).
    if (rest.substring(last.end).trim().isNotEmpty) break;
    final token = last.group(0)!;
    // تجنّب التقاط سنة أو رقم مرجعي بلا كسور عشرية في الوصف:
    // مبالغ الكشف دائماً بكسرين عشريين.
    if (!token.contains('.')) break;
    final value = parseBankAmount(token);
    if (value == null) break;
    final upper = token.toUpperCase();
    amounts.insert(0, value);
    suffixes.insert(
      0,
      upper.endsWith('CR')
          ? 'CR'
          : upper.endsWith('DR')
              ? 'DR'
              : '',
    );
    rest = rest.substring(0, last.start).trim();
    // إزالة فاصل متبقٍّ في نهاية الوصف بعد قص المبلغ (TESCO £
    // أو TESCO -)، دون لمس سالب ملتصق بمبلغ سابق (2.00-)
    // حتى لا تضيع إشارته عند إعادة المطابقة.
    var cleaned = rest;
    while (true) {
      final next =
          cleaned.replaceAll(RegExp(r'(\s[£\-–—]|[£])\s*$'), '').trim();
      if (next == cleaned) break;
      cleaned = next;
    }
    rest = cleaned;
  }
  return (rest, amounts, suffixes);
}

bool _looksLikeCredit(String description) {
  final normalized = normalizeBankDescription(description);
  const words = [
    'SALARY',
    'WAGES',
    'UNIVERSAL CREDIT',
    'DWP',
    'REFUND',
    'DEPOSIT',
    'PAID IN',
    'CREDIT',
    'FPI',
    'BGC',
    'TRANSFER IN',
    'HMRC',
    'CHILD BENEFIT',
    'PENSION',
  ];
  final raw = description.toUpperCase();
  for (final word in words) {
    if (_containsPhrase(normalized, word) || raw.contains(word)) {
      return true;
    }
  }
  return false;
}

bool _looksLikeDebit(String description) {
  final raw = description.toUpperCase().trim();
  const prefixes = [
    'DD ',
    'VIS ',
    'DEB ',
    'CPT ',
    'CHQ ',
    'SO ',
    'FPO ',
    'ATM ',
    'POS ',
  ];
  for (final prefix in prefixes) {
    if (raw.startsWith(prefix)) return true;
  }
  final normalized = normalizeBankDescription(description);
  const words = [
    'PAYMENT',
    'PURCHASE',
    'WITHDRAWAL',
    'FEE',
    'CHARGE',
    'INTEREST CHARGED',
    'DIRECT DEBIT',
  ];
  for (final word in words) {
    if (_containsPhrase(normalized, word)) return true;
  }
  return false;
}

/// تحليل نص كشف Lloyds PDF المستخرج (PDFBox).
///
/// الاتجاه (خارج/داخل) والرصيد: آخر مبلغ في السطر هو الرصيد
/// الجاري متى وُجد مبلغ قبله. يُحسم الاتجاه بحساب الرصيد أولاً
/// (الرصيد السابق ناقص المبلغ = الرصيد الجديد يعني مالاً خارجاً،
/// وزائد المبلغ يعني مالاً داخلاً)، ثم بكلمات الوصف الدالة
/// (SALARY/DWP داخل، DD/VIS خارج)، ثم بلاحقة CR/DR أو الإشارة.
/// سطر لا يمكن حسم اتجاهه يُعدّ غير محلَّل ولا يُستورد تخميناً.
///
/// إن لم يجد التحليل سطراً بسطر شيئاً يذكر جرّب إعادة البناء
/// من الأعمدة، لأن استخراج PDFBox قد يأتي عموداً بعد عمود لا
/// سطراً بعد سطر، ولا تُقبل إعادة البناء إلا إن فسّرت معاملات
/// أكثر. وكل نتيجة أو خطأ يحمل تشخيصاً آمناً للمشاركة.
BankStatementParseResult parseLloydsPdfText(String text) {
  // نص مستخرج فارغ أو بلا أي حرف/رقم: PDF صورة ممسوحة غالباً،
  // ورسالته مختلفة عن "لا معاملات إنفاق".
  if (!RegExp(r'[A-Za-z0-9]').hasMatch(text)) {
    throw BankStatementParseException(
      'noText',
      diagnostic: _buildDiagnostic(
        fileType: 'PDF',
        nonEmptyLines: const [],
        unparsed: 0,
        credits: 0,
        spending: 0,
      ),
    );
  }
  final lines = text
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
      .toList();
  final nonEmptyLines = lines.where((l) => l.isNotEmpty).toList();

  // تاريخ نهاية الكشف لتخمين سنة التواريخ بلا سنة.
  DateTime? statementEnd;
  for (final line in lines) {
    for (final match in RegExp(
            r'\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}|\d{1,2}\s+[A-Za-z]{3,9}\s+\d{2,4}|[A-Za-z]{3,9}\s+\d{1,2},?\s+\d{2,4}')
        .allMatches(line)) {
      final parsed = parseBankDate(match.group(0)!);
      if (parsed != null &&
          (statementEnd == null || parsed.isAfter(statementEnd))) {
        statementEnd = parsed;
      }
    }
  }

  final rawEntries = <_PdfRawEntry>[];
  double? openingBalance;
  var malformedCount = 0;

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.isEmpty) continue;
    final upper = line.toUpperCase();

    // رصيد مرحّل/افتتاحي: يضبط الرصيد السابق ولا يُعدّ معاملة.
    if (upper.contains('BROUGHT FORWARD') ||
        upper.contains('OPENING BALANCE') ||
        upper.contains('BALANCE FORWARD')) {
      final (_, amounts, _) = _splitTrailingAmounts(line);
      if (amounts.isNotEmpty) openingBalance = amounts.last.abs();
      continue;
    }
    if (upper.contains('CARRIED FORWARD') ||
        upper.contains('CLOSING BALANCE')) {
      continue;
    }
    if (_isPdfFurniture(line)) continue;

    final dateMatch = _pdfDateAtStart.firstMatch(line);
    if (dateMatch != null) {
      final date = parseBankDate(
        dateMatch.group(1)!,
        statementEnd: statementEnd,
      );
      final rest = (dateMatch.group(2) ?? '').trim();
      if (date == null) {
        malformedCount++;
        continue;
      }
      final (description, amounts, suffixes) = _splitTrailingAmounts(rest);
      rawEntries.add(_PdfRawEntry(
        date: date,
        description: description,
        amounts: amounts,
        amountSuffixes: suffixes,
        lineIndex: i,
      ));
      continue;
    }

    // سطر بلا تاريخ: إما مبالغ وحدها تكمل معاملة سابقة بلا
    // مبالغ، أو تكملة وصف، أو سطر يشبه معاملة ولا يُحلَّل.
    final (textPart, amounts, suffixes) = _splitTrailingAmounts(line);
    final last = rawEntries.isEmpty ? null : rawEntries.last;
    if (amounts.isNotEmpty && textPart.isEmpty) {
      if (last != null && last.amounts.isEmpty) {
        last.amounts = amounts;
        last.amountSuffixes.addAll(suffixes);
      } else {
        malformedCount++;
      }
      continue;
    }
    if (last != null && amounts.isEmpty) {
      // تكملة وصف متعدد الأسطر، ما لم يكن أثاث صفحة.
      if (!_isPdfFurniture(line)) {
        last.description = '${last.description} $line'.trim();
      }
      continue;
    }
    if (amounts.isNotEmpty) {
      if (last != null && last.amounts.isEmpty) {
        // وصف متعدد الأسطر ومبالغه في السطر الثاني.
        if (textPart.isNotEmpty) {
          last.description = '${last.description} $textPart'.trim();
        }
        last.amounts = amounts;
        last.amountSuffixes.addAll(suffixes);
      } else {
        // نص ومبالغ بلا تاريخ ولا معاملة سابقة تنتظر مبالغ:
        // يشبه معاملة لكنه ناقص — يُعدّ ولا يُخفى.
        malformedCount++;
      }
    }
    // نص بلا مبالغ ولا معاملة سابقة: ترويسة/عنوان، يُتجاهل.
  }

  // ترتيب زمني لحساب الرصيد: الكشوف عادة تصاعدية، وبعض
  // العروض تنازلية؛ نعالج من الأقدم إلى الأحدث في الحالتين
  // ونعيد النتائج بترتيب ظهورها الأصلي في الملف.
  final descending = rawEntries.length > 1 &&
      rawEntries.first.date.isAfter(rawEntries.last.date);
  final chronological =
      descending ? rawEntries.reversed.toList() : List.of(rawEntries);

  final transactionsByIndex = <int, BankStatementTransaction>{};
  var creditCount = 0;
  var creditTotal = 0.0;
  double? previousBalance = openingBalance;

  for (final entry in chronological) {
    if (entry.amounts.isEmpty || entry.description.trim().isEmpty) {
      malformedCount++;
      continue;
    }

    double? amount;
    bool? isCredit;
    double? newBalance;

    if (entry.amounts.length >= 3) {
      // خارج + داخل + رصيد (أحدهما صفر عادة).
      final out = entry.amounts[entry.amounts.length - 3].abs();
      final into = entry.amounts[entry.amounts.length - 2].abs();
      newBalance = entry.amounts.last.abs();
      if (out > 0 && into == 0) {
        amount = out;
        isCredit = false;
      } else if (into > 0 && out == 0) {
        amount = into;
        isCredit = true;
      }
    } else if (entry.amounts.length == 2) {
      // مبلغ المعاملة + الرصيد الجاري (الأخير دائماً الرصيد).
      amount = entry.amounts.first.abs();
      newBalance = entry.amounts.last.abs();
      final suffix = entry.amountSuffixes.first;
      if (suffix == 'CR') {
        isCredit = true;
      } else if (suffix == 'DR' || entry.amounts.first < 0) {
        isCredit = false;
      } else if (previousBalance != null) {
        final prev = previousBalance;
        if (((prev - amount) - newBalance).abs() < 0.011) {
          isCredit = false;
        } else if (((prev + amount) - newBalance).abs() < 0.011) {
          isCredit = true;
        } else if (newBalance < prev) {
          isCredit = false;
        } else if (newBalance > prev) {
          isCredit = true;
        }
      }
      if (isCredit == null) {
        if (_looksLikeCredit(entry.description)) {
          isCredit = true;
        } else if (_looksLikeDebit(entry.description)) {
          isCredit = false;
        }
      }
    } else {
      // مبلغ واحد: لا عمود رصيد في هذا السطر.
      final signed = entry.amounts.first;
      amount = signed.abs();
      final suffix = entry.amountSuffixes.first;
      if (suffix == 'CR') {
        isCredit = true;
      } else if (suffix == 'DR' || signed < 0) {
        isCredit = false;
      } else if (_looksLikeCredit(entry.description)) {
        isCredit = true;
      } else if (_looksLikeDebit(entry.description)) {
        isCredit = false;
      }
      // بلا رصيد سابق ولا كلمات دالة: الافتراضي مال خارج،
      // فأغلب المعاملات إنفاق، والمستخدم يراجع قبل الحفظ.
      isCredit ??= false;
    }

    if (amount == null || amount <= 0 || isCredit == null) {
      malformedCount++;
      if (newBalance != null) previousBalance = newBalance;
      continue;
    }
    if (newBalance != null) previousBalance = newBalance;

    if (isCredit) {
      creditCount++;
      creditTotal += amount;
    } else {
      transactionsByIndex[entry.lineIndex] = _makeTransaction(
        date: entry.date,
        description: entry.description,
        amount: amount,
        type: '',
        source: BankStatementSource.lloydsPdf,
      );
    }
  }

  final transactions = [
    for (final entry in rawEntries)
      if (transactionsByIndex.containsKey(entry.lineIndex))
        transactionsByIndex[entry.lineIndex]!,
  ];

  // تحليل سطراً بسطر لم يجد شيئاً، أو وجد قليلاً مع أسطر غير
  // محللة كثيرة (في الاستخراج العمودي يمتص آخر سطر تاريخ أول
  // مبلغ فيبدو كمعاملة واحدة زائفة): جرّب إعادة البناء العمودي.
  // لا تُقبل إعادة البناء إلا إن فسّرت معاملات أكثر مما فسّره
  // التحليل سطراً بسطر، فلا تحل محل تحليل سليم أبداً.
  final lineTotal = transactions.length + creditCount;
  if (transactions.isEmpty ||
      (malformedCount >= 3 && malformedCount > lineTotal)) {
    final rebuilt = _tryColumnOrderReconstruction(
      lines: lines,
      openingBalance: openingBalance,
      statementEnd: statementEnd,
    );
    if (rebuilt != null &&
        rebuilt.transactions.length + rebuilt.creditCount > lineTotal) {
      return BankStatementParseResult(
        transactions: rebuilt.transactions,
        creditCount: rebuilt.creditCount,
        creditTotal: rebuilt.creditTotal,
        malformedCount: 0,
        source: BankStatementSource.lloydsPdf,
        diagnostic: _buildDiagnostic(
          fileType: 'PDF',
          nonEmptyLines: nonEmptyLines,
          unparsed: 0,
          credits: rebuilt.creditCount,
          spending: rebuilt.transactions.length,
          usedColumnFallback: true,
        ),
      );
    }
    if (rawEntries.isEmpty) {
      throw BankStatementParseException(
        'unrecognised',
        diagnostic: _buildDiagnostic(
          fileType: 'PDF',
          nonEmptyLines: nonEmptyLines,
          unparsed: malformedCount,
          credits: 0,
          spending: 0,
        ),
      );
    }
  }

  return BankStatementParseResult(
    transactions: transactions,
    creditCount: creditCount,
    creditTotal: creditTotal,
    malformedCount: malformedCount,
    source: BankStatementSource.lloydsPdf,
    diagnostic: _buildDiagnostic(
      fileType: 'PDF',
      nonEmptyLines: nonEmptyLines,
      unparsed: malformedCount,
      credits: creditCount,
      spending: transactions.length,
    ),
  );
}

// ---------------------------------------------------------------------------
// إعادة البناء العمودي (بديل عند فشل التحليل سطراً بسطر)
// ---------------------------------------------------------------------------

/// نتيجة إعادة بناء عمودي ناجحة.
typedef _ColumnRebuild = ({
  List<BankStatementTransaction> transactions,
  int creditCount,
  double creditTotal,
});

RegExpMatch? _firstMatchFrom(RegExp pattern, String text, int start) {
  for (final match in pattern.allMatches(text, start)) {
    return match;
  }
  return null;
}

void _addDescriptionFragment(
  List<({int order, String text})> fragments,
  int order,
  String raw,
) {
  var text = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  text = text.replaceAll(RegExp(r'^[£\-–—\s]+|[£\-–—\s]+$'), '').trim();
  // وصف حقيقي يحتوي حرفاً؛ علامات ترقيم أو أرقام وحدها ليست وصفاً.
  if (text.isEmpty || !RegExp(r'[A-Za-z]').hasMatch(text)) return;
  fragments.add((order: order, text: text));
}

/// تلميح اتجاه من لاحقة CR/DR أو الإشارة أو كلمات الوصف،
/// أو null إن لم يوجد تلميح.
bool? _directionHint(
  ({double value, String suffix, double? balance}) pair,
  String description,
) {
  if (pair.suffix == 'CR') return true;
  if (pair.suffix == 'DR' || pair.value < 0) return false;
  if (_looksLikeCredit(description)) return true;
  if (_looksLikeDebit(description)) return false;
  return null;
}

bool _sameRebuild(_ColumnRebuild a, _ColumnRebuild b) {
  if (a.creditCount != b.creditCount ||
      (a.creditTotal - b.creditTotal).abs() >= 0.011 ||
      a.transactions.length != b.transactions.length) {
    return false;
  }
  for (var i = 0; i < a.transactions.length; i++) {
    final x = a.transactions[i];
    final y = b.transactions[i];
    if (x.date != y.date ||
        x.description != y.description ||
        (x.amount - y.amount).abs() >= 0.011) {
      return false;
    }
  }
  return true;
}

/// إعادة بناء المعاملات عندما يستخرج PDFBox النص عموداً بعد
/// عمود: كل التواريخ ثم كل الأوصاف ثم كل المبالغ ثم الأرصدة،
/// فيفشل التحليل سطراً بسطر رغم أن البيانات كلها موجودة.
/// تُستدعى فقط عندما لا يجد التحليل سطراً بسطر شيئاً يذكر،
/// وتُعلَّم النتيجة في التشخيص (usedColumnFallback).
///
/// نجمع التواريخ والأوصاف والمبالغ بترتيب ظهورها في المستند
/// ونربطها بالموضع (الأول بالأول...). لا يُقبل البناء إلا بشروط
/// صارمة، وأي غموض يعيد null بدل التخمين ويبقى التشخيص بديلاً:
/// * تاريخان على الأقل، والتواريخ رتيبة (تصاعدية أو تنازلية).
/// * عدد الأوصاف يساوي عدد التواريخ تماماً.
/// * عدد المبالغ يساوي عدد التواريخ (بلا عمود رصيد) أو ضعفه
///   (مبلغ + رصيد لكل معاملة).
/// * مع عمود الرصيد يجب أن يتحقق حساب الرصيد لكل معاملة:
///   فرق الرصيد يساوي مبلغ المعاملة تماماً، في ترتيب كتل
///   (المبالغ ثم الأرصدة) أو ترتيب متناوب (مبلغ، رصيد، ...)،
///   ولا يُقبل إلا ترتيب واحد متحقق، أو ترتيبان بنتيجة واحدة.
_ColumnRebuild? _tryColumnOrderReconstruction({
  required List<String> lines,
  required double? openingBalance,
  required DateTime? statementEnd,
}) {
  // جمع الرموز بترتيب المستند: تواريخ ومبالغ ونصوص وصف.
  final dates = <({int order, DateTime date})>[];
  final amounts = <({int order, double value, String suffix})>[];
  final fragments = <({int order, String text})>[];
  var order = 0;

  for (final line in lines) {
    if (line.isEmpty) continue;
    final upper = line.toUpperCase();
    if (upper.contains('BROUGHT FORWARD') ||
        upper.contains('OPENING BALANCE') ||
        upper.contains('BALANCE FORWARD') ||
        upper.contains('CARRIED FORWARD') ||
        upper.contains('CLOSING BALANCE')) {
      continue;
    }
    if (_isPdfFurniture(line)) continue;

    var pos = 0;
    while (pos < line.length) {
      final dateMatch = _firstMatchFrom(_pdfDateToken, line, pos);
      final amountMatch = _firstMatchFrom(_pdfAmountTokenStrict, line, pos);
      // الأقرب بداية أولاً؛ عند التساوي التاريخ.
      final RegExpMatch? next;
      final bool nextIsDate;
      if (dateMatch != null &&
          (amountMatch == null || dateMatch.start <= amountMatch.start)) {
        next = dateMatch;
        nextIsDate = true;
      } else if (amountMatch != null) {
        next = amountMatch;
        nextIsDate = false;
      } else {
        next = null;
        nextIsDate = false;
      }
      if (next == null) {
        _addDescriptionFragment(fragments, order++, line.substring(pos));
        break;
      }
      if (next.start > pos) {
        _addDescriptionFragment(
            fragments, order++, line.substring(pos, next.start));
      }
      final token = next.group(0)!;
      if (nextIsDate) {
        final parsed = parseBankDate(token, statementEnd: statementEnd);
        if (parsed == null) return null; // تاريخ غير مفهوم: غموض
        dates.add((order: order++, date: parsed));
      } else {
        final value = parseBankAmount(token);
        if (value == null) return null;
        final tokenUpper = token.toUpperCase();
        amounts.add((
          order: order++,
          value: value,
          suffix: tokenUpper.endsWith('CR')
              ? 'CR'
              : tokenUpper.endsWith('DR')
                  ? 'DR'
                  : '',
        ));
      }
      pos = next.end;
    }
  }

  final n = dates.length;
  if (n < 2 || amounts.isEmpty) return null;

  // نص قبل أول تاريخ (عنوان/ترويسة) ونص بعد آخر مبلغ (تذييل)
  // ليس أوصاف معاملات في الترتيب العمودي.
  final firstDateOrder = dates.first.order;
  final lastAmountOrder = amounts.last.order;
  final descriptions = [
    for (final f in fragments)
      if (f.order > firstDateOrder && f.order < lastAmountOrder) f.text,
  ];
  if (descriptions.length != n) return null;
  if (amounts.length != n && amounts.length != 2 * n) return null;

  // التواريخ رتيبة حتماً، وإلا فالربط بالموضع غير موثوق.
  var ascending = true;
  var descendingOrder = true;
  for (var i = 1; i < n; i++) {
    if (dates[i].date.isBefore(dates[i - 1].date)) ascending = false;
    if (dates[i].date.isAfter(dates[i - 1].date)) descendingOrder = false;
  }
  if (!ascending && !descendingOrder) return null;
  final reversed = descendingOrder && !ascending;

  var chronoDates = [for (final d in dates) d.date];
  var chronoDescriptions = List.of(descriptions);
  if (reversed) {
    chronoDates = chronoDates.reversed.toList();
    chronoDescriptions = chronoDescriptions.reversed.toList();
  }

  // بناء النتائج من أزواج (مبلغ، رصيد) بترتيب المستند، مع
  // التحقق من حساب الرصيد متى وُجد عمود رصيد.
  _ColumnRebuild? buildFromPairs(
    List<({double value, String suffix, double? balance})> docPairs,
  ) {
    final chronoPairs = reversed ? docPairs.reversed.toList() : docPairs;
    final isCredit = List<bool?>.filled(n, null);
    if (chronoPairs.first.balance != null) {
      for (var i = 0; i < n; i++) {
        final amount = chronoPairs[i].value.abs();
        if (amount <= 0) return null;
        final balance = chronoPairs[i].balance!;
        final double? prev =
            i == 0 ? openingBalance : chronoPairs[i - 1].balance;
        if (prev == null) {
          // أول معاملة بلا رصيد افتتاحي: الاتجاه من تلميح فقط،
          // وإلا غموض لا يُخمَّن.
          isCredit[i] =
              _directionHint(chronoPairs[i], chronoDescriptions[i]);
          if (isCredit[i] == null) return null;
        } else {
          final delta = balance - prev;
          if (delta == 0 || (delta.abs() - amount).abs() >= 0.011) {
            return null;
          }
          isCredit[i] = delta > 0;
        }
      }
    } else {
      for (var i = 0; i < n; i++) {
        if (chronoPairs[i].value.abs() <= 0) return null;
        // بلا عمود رصيد: تلميح الاتجاه، والافتراضي مال خارج
        // كما في سطر بمبلغ واحد، والمستخدم يراجع قبل الحفظ.
        isCredit[i] =
            _directionHint(chronoPairs[i], chronoDescriptions[i]) ?? false;
      }
    }

    final transactions = <BankStatementTransaction>[];
    var creditCount = 0;
    var creditTotal = 0.0;
    for (var docIndex = 0; docIndex < n; docIndex++) {
      final chronoIndex = reversed ? n - 1 - docIndex : docIndex;
      final amount = chronoPairs[chronoIndex].value.abs();
      if (isCredit[chronoIndex]!) {
        creditCount++;
        creditTotal += amount;
      } else {
        transactions.add(_makeTransaction(
          date: chronoDates[chronoIndex],
          description: chronoDescriptions[chronoIndex],
          amount: amount,
          type: '',
          source: BankStatementSource.lloydsPdf,
        ));
      }
    }
    return (
      transactions: transactions,
      creditCount: creditCount,
      creditTotal: creditTotal,
    );
  }

  if (amounts.length == n) {
    return buildFromPairs([
      for (final a in amounts)
        (value: a.value, suffix: a.suffix, balance: null),
    ]);
  }
  // ضعف العدد: كتلة (كل المبالغ ثم كل الأرصدة) أو متناوب
  // (مبلغ، رصيد، مبلغ، رصيد...). حساب الرصيد يحسم أيهما.
  final block = buildFromPairs([
    for (var i = 0; i < n; i++)
      (
        value: amounts[i].value,
        suffix: amounts[i].suffix,
        balance: amounts[n + i].value,
      ),
  ]);
  final interleaved = buildFromPairs([
    for (var i = 0; i < n; i++)
      (
        value: amounts[2 * i].value,
        suffix: amounts[2 * i].suffix,
        balance: amounts[2 * i + 1].value,
      ),
  ]);
  if (block != null && interleaved != null) {
    return _sameRebuild(block, interleaved) ? block : null;
  }
  return block ?? interleaved;
}
