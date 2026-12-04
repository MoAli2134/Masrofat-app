// نماذج البيانات لتطبيق مصروفات البيت
// كل المبالغ بالجنيه الإسترليني £ والتواريخ بصيغة ISO yyyy-MM-dd

/// فئات المصروفات
const List<String> expenseCategories = [
  'تسوق',
  'فواتير',
  'إيجار',
  'أكل وشرب',
  'مواصلات',
  'صحة',
  'أخرى',
];

/// طرق الدفع
const List<String> paymentMethods = ['كاش', 'بطاقة'];

/// فئات مستلزمات البيت — مفاتيح أقسام ثابتة (تُعرض مترجمة)
/// القيم القديمة ('أكل'، 'تنظيف'، 'أخرى') تُهاجَر في قاعدة البيانات
/// إلى 'other' / 'cleaning' عند الترقية إلى الإصدار 3.
const List<String> supplyCategories = [
  'fruits',
  'vegetables',
  'meat',
  'poultry',
  'dairy',
  'bakery',
  'drinks',
  'cleaning',
  'other',
];

/// أنواع الفواتير — مفاتيح ثابتة (تُعرض مترجمة)
const List<String> billTypes = [
  'water',
  'electricity',
  'gas',
  'rent',
  'council_tax',
  'internet',
  'phone',
  'insurance',
  'tv_licence',
  'other',
];

/// ألوان الفئات (تستخدم في الرسم البياني)
const Map<String, int> categoryColors = {
  'تسوق': 0xFF2196F3,
  'فواتير': 0xFFFF9800,
  'إيجار': 0xFF9C27B0,
  'أكل وشرب': 0xFF4CAF50,
  'مواصلات': 0xFF00BCD4,
  'صحة': 0xFFE91E63,
  'أخرى': 0xFF9E9E9E,
};

/// مصروف واحد
class Expense {
  final int? id;
  final double amount;
  final String category;
  final DateTime date;
  final String note;
  final String paymentMethod;

  Expense({
    this.id,
    required this.amount,
    required this.category,
    required this.date,
    this.note = '',
    this.paymentMethod = 'كاش',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String().substring(0, 10),
      'note': note,
      'paymentMethod': paymentMethod,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      date: DateTime.parse(map['date'] as String),
      note: (map['note'] as String?) ?? '',
      paymentMethod: (map['paymentMethod'] as String?) ?? 'كاش',
    );
  }
}

/// ميزانية شهرية (إجمالية أو لفئة معينة)
/// category = '__total__' تعني الميزانية الإجمالية للشهر
class Budget {
  final int? id;
  final String category;
  final double amount;

  Budget({this.id, required this.category, required this.amount});

  Map<String, dynamic> toMap() {
    return {'id': id, 'category': category, 'amount': amount};
  }

  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'] as int?,
      category: map['category'] as String,
      amount: (map['amount'] as num).toDouble(),
    );
  }
}

/// فاتورة متكررة (إيجار، كهرباء، غاز، إنترنت...)
class Bill {
  final int? id;
  final String name;
  final double amount;
  final int dueDay; // يوم الاستحقاق في الشهر (1-31)
  final bool isPaid;
  final String paidMonth; // الشهر الذي تم الدفع فيه بصيغة yyyy-MM
  final String type; // مفتاح نوع الفاتورة من billTypes ('other' افتراضياً)

  Bill({
    this.id,
    required this.name,
    required this.amount,
    required this.dueDay,
    this.isPaid = false,
    this.paidMonth = '',
    this.type = 'other',
  });

  /// هل الفاتورة مدفوعة في الشهر الحالي؟
  bool get paidThisMonth {
    if (!isPaid || paidMonth.isEmpty) return false;
    final now = DateTime.now();
    final current = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return paidMonth == current;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'amount': amount,
      'dueDay': dueDay,
      'isPaid': isPaid ? 1 : 0,
      'paidMonth': paidMonth,
      'type': type,
    };
  }

  factory Bill.fromMap(Map<String, dynamic> map) {
    return Bill(
      id: map['id'] as int?,
      name: map['name'] as String,
      amount: (map['amount'] as num).toDouble(),
      dueDay: map['dueDay'] as int,
      isPaid: (map['isPaid'] as int) == 1,
      paidMonth: (map['paidMonth'] as String?) ?? '',
      type: (map['type'] as String?) ?? 'other',
    );
  }

  Bill copyWith({
    int? id,
    String? name,
    double? amount,
    int? dueDay,
    bool? isPaid,
    String? paidMonth,
    String? type,
  }) {
    return Bill(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      dueDay: dueDay ?? this.dueDay,
      isPaid: isPaid ?? this.isPaid,
      paidMonth: paidMonth ?? this.paidMonth,
      type: type ?? this.type,
    );
  }
}

/// قسم مخصص يضيفه المستخدم لقائمة المستلزمات
class CustomSupplySection {
  final int? id;
  final String key; // مثل 'custom_1700000000000'
  final String nameAr;
  final String nameEn;

  const CustomSupplySection({
    this.id,
    required this.key,
    required this.nameAr,
    required this.nameEn,
  });

  String displayName(bool isArabic) =>
      isArabic ? nameAr : (nameEn.isEmpty ? nameAr : nameEn);

  CustomSupplySection copyWith(
      {int? id, String? key, String? nameAr, String? nameEn}) {
    return CustomSupplySection(
      id: id ?? this.id,
      key: key ?? this.key,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'key': key,
        'name_ar': nameAr,
        'name_en': nameEn,
      };

  factory CustomSupplySection.fromMap(Map<String, dynamic> map) {
    return CustomSupplySection(
      id: map['id'] as int?,
      key: map['key'] as String,
      nameAr: (map['name_ar'] as String?) ?? '',
      nameEn: (map['name_en'] as String?) ?? '',
    );
  }
}

/// عنصر مخصص يضيفه المستخدم داخل قسم من أقسام المستلزمات
class CustomSupplyItem {
  final int? id;
  final String sectionKey; // مفتاح القسم (جاهز أو مخصص)
  final String nameAr;
  final String nameEn;

  const CustomSupplyItem({
    this.id,
    required this.sectionKey,
    required this.nameAr,
    required this.nameEn,
  });

  String displayName(bool isArabic) =>
      isArabic ? nameAr : (nameEn.isEmpty ? nameAr : nameEn);

  CustomSupplyItem copyWith(
      {int? id, String? sectionKey, String? nameAr, String? nameEn}) {
    return CustomSupplyItem(
      id: id ?? this.id,
      sectionKey: sectionKey ?? this.sectionKey,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'section_key': sectionKey,
        'name_ar': nameAr,
        'name_en': nameEn,
      };

  factory CustomSupplyItem.fromMap(Map<String, dynamic> map) {
    return CustomSupplyItem(
      id: map['id'] as int?,
      sectionKey: map['section_key'] as String,
      nameAr: (map['name_ar'] as String?) ?? '',
      nameEn: (map['name_en'] as String?) ?? '',
    );
  }
}

/// نوع فاتورة مخصص يضيفه المستخدم
class CustomBillType {
  final int? id;
  final String key; // مثل 'custom_1700000000000'
  final String nameAr;
  final String nameEn;

  const CustomBillType({
    this.id,
    required this.key,
    required this.nameAr,
    required this.nameEn,
  });

  String displayName(bool isArabic) =>
      isArabic ? nameAr : (nameEn.isEmpty ? nameAr : nameEn);

  CustomBillType copyWith({int? id, String? key, String? nameAr, String? nameEn}) {
    return CustomBillType(
      id: id ?? this.id,
      key: key ?? this.key,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'key': key,
        'name_ar': nameAr,
        'name_en': nameEn,
      };

  factory CustomBillType.fromMap(Map<String, dynamic> map) {
    return CustomBillType(
      id: map['id'] as int?,
      key: map['key'] as String,
      nameAr: (map['name_ar'] as String?) ?? '',
      nameEn: (map['name_en'] as String?) ?? '',
    );
  }
}

/// تجاوز اسم لعنصر جاهز (قسم أو عنصر مستلزمات أو نوع فاتورة).
/// العناصر الجاهزة لا تُعدَّل في مكانها؛ تُحفظ التسمية الجديدة هنا.
/// kind: 'section' | 'supply_item' | 'bill_type'
/// key: مفتاح العنصر الجاهز، وللعنصر يكون 'sectionKey:itemKey'.
class NameOverride {
  final String kind;
  final String key;
  final String nameAr;
  final String nameEn;

  const NameOverride({
    required this.kind,
    required this.key,
    required this.nameAr,
    required this.nameEn,
  });

  String displayName(bool isArabic) =>
      isArabic ? nameAr : (nameEn.isEmpty ? nameAr : nameEn);

  Map<String, dynamic> toMap() => {
        'kind': kind,
        'key': key,
        'name_ar': nameAr,
        'name_en': nameEn,
      };

  factory NameOverride.fromMap(Map<String, dynamic> map) {
    return NameOverride(
      kind: map['kind'] as String,
      key: map['key'] as String,
      nameAr: (map['name_ar'] as String?) ?? '',
      nameEn: (map['name_en'] as String?) ?? '',
    );
  }
}

/// عنصر في قائمة مستلزمات البيت
class SupplyItem {
  final int? id;
  final String name;
  final int quantity;
  final String category;
  final double estimatedPrice;
  final bool isPurchased;

  SupplyItem({
    this.id,
    required this.name,
    this.quantity = 1,
    this.category = 'other',
    this.estimatedPrice = 0,
    this.isPurchased = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'category': category,
      'estimatedPrice': estimatedPrice,
      'isPurchased': isPurchased ? 1 : 0,
    };
  }

  factory SupplyItem.fromMap(Map<String, dynamic> map) {
    return SupplyItem(
      id: map['id'] as int?,
      name: map['name'] as String,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      category: (map['category'] as String?) ?? 'other',
      estimatedPrice: (map['estimatedPrice'] as num?)?.toDouble() ?? 0,
      isPurchased: (map['isPurchased'] as int?) == 1,
    );
  }

  SupplyItem copyWith({
    int? id,
    String? name,
    int? quantity,
    String? category,
    double? estimatedPrice,
    bool? isPurchased,
  }) {
    return SupplyItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      category: category ?? this.category,
      estimatedPrice: estimatedPrice ?? this.estimatedPrice,
      isPurchased: isPurchased ?? this.isPurchased,
    );
  }
}

/// تنسيق المبلغ بالجنيه الإسترليني
String formatPounds(double amount) {
  return '£${amount.toStringAsFixed(2)}';
}

/// نص الشهر الحالي بصيغة yyyy-MM
String currentMonthKey() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}';
}

/// اسم الشهر بالعربية (اسم بسيط للعرض)
String monthNameArabic(int year, int month) {
  const names = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  return '${names[month - 1]} $year';
}
