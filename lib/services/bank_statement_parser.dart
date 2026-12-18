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
class BankStatementParseException implements Exception {
  /// 'empty' | 'unrecognised'
  final String code;
  const BankStatementParseException(this.code);

  @override
  String toString() => 'BankStatementParseException($code)';
}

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

  const BankStatementParseResult({
    required this.transactions,
    required this.creditCount,
    required this.creditTotal,
    required this.malformedCount,
    required this.source,
  });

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
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}

/// تحليل تاريخ بصيغ الكشوف الشائعة:
/// DD/MM/YYYY وDD-MM-YYYY وYYYY-MM-DD وDD MMM YYYY وDD MMM YY
/// وDD MMM (بلا سنة، تستخدم [fallbackYear] مع تعديل ديسمبر/يناير
/// مقابل [statementEnd] إن وُجد).
DateTime? parseBankDate(
  String text, {
  int? fallbackYear,
  DateTime? statementEnd,
}) {
  final value = text.trim().toUpperCase().replaceAll(',', ' ');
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
  m = RegExp(r'^(\d{1,2})\s+([A-Z]+)(?:\s+(\d{2,4}))?$').firstMatch(value);
  if (m != null) {
    final month = _monthNames[m.group(2)!];
    if (month == null) return null;
    final day = int.parse(m.group(1)!);
    final yearText = m.group(3);
    if (yearText != null) {
      var year = int.parse(yearText);
      if (year < 100) year += 2000;
      return _validDate(year, month, day);
    }
    var year = statementEnd?.year ?? fallbackYear ?? DateTime.now().year;
    if (statementEnd != null && month > statementEnd.month) year--;
    return _validDate(year, month, day);
  }
  return null;
}

/// تحليل مبلغ: فواصل آلاف، £، أقواس للسالب، لاحقة CR/DR.
double? parseBankAmount(String text) {
  var value = text.trim().toUpperCase();
  if (value.isEmpty) return null;
  var negative = false;
  if (value.startsWith('(') && value.endsWith(')')) {
    negative = true;
    value = value.substring(1, value.length - 1).trim();
  }
  if (value.endsWith('CR')) {
    value = value.substring(0, value.length - 2).trim();
  } else if (value.endsWith('DR')) {
    negative = true;
    value = value.substring(0, value.length - 2).trim();
  }
  value =
      value.replaceAll('£', '').replaceAll(',', '').replaceAll(' ', '').trim();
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
  if (content.trim().isEmpty) {
    throw const BankStatementParseException('empty');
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
    throw const BankStatementParseException('unrecognised');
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
  r'^(\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}|\d{4}-\d{1,2}-\d{1,2}|\d{1,2}\s+(?:JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|SEPT|OCT|NOV|DEC)[A-Z]*(?:\s+\d{2,4})?)\b\s*(.*)$',
  caseSensitive: false,
);

final RegExp _pdfAmountToken = RegExp(
  r'\(?-?£?\s?\d{1,3}(?:,\d{3})*(?:\.\d{2})\)?(?:\s?(?:CR|DR))?|-?£?\s?\d+\.\d{2}(?:\s?(?:CR|DR))?',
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
    // إزالة £ أو - متبقية في نهاية الوصف بعد قص المبلغ.
    rest = rest.replaceAll(RegExp(r'[£\-–—\s]+$'), '').trim();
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
BankStatementParseResult parseLloydsPdfText(String text) {
  if (text.trim().isEmpty) {
    throw const BankStatementParseException('empty');
  }
  final lines = text
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
      .toList();

  // تاريخ نهاية الكشف لتخمين سنة التواريخ بلا سنة.
  DateTime? statementEnd;
  for (final line in lines) {
    for (final match in RegExp(
            r'\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}|\d{1,2}\s+[A-Za-z]{3,9}\s+\d{2,4}')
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

  if (rawEntries.isEmpty) {
    throw const BankStatementParseException('unrecognised');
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

  return BankStatementParseResult(
    transactions: transactions,
    creditCount: creditCount,
    creditTotal: creditTotal,
    malformedCount: malformedCount,
    source: BankStatementSource.lloydsPdf,
  );
}
