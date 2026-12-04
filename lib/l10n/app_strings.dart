// Central localization for the household expenses app.
// Arabic ('ar') is the default language; English ('en') is the second language.
// All user-visible strings live here — no Arabic/English text is hardcoded
// in the screens. Stored data (categories, payment methods, supply
// categories) stays in Arabic in the database and is translated here
// only at display time.
import 'language_service.dart';

class AppStrings {
  AppStrings._();

  /// Current language code ('ar' or 'en').
  static String get lang => LanguageService.instance.current;
  static bool get isArabic => lang == 'ar';

  static const Map<String, Map<String, String>> _values = {
    // App / navigation
    'appTitle': {'ar': 'Mo House', 'en': 'Mo House'},
    'navHome': {'ar': 'الرئيسية', 'en': 'Home'},
    'navExpenses': {'ar': 'المصروفات', 'en': 'Expenses'},
    'navBudget': {'ar': 'الميزانية', 'en': 'Budget'},
    'navBills': {'ar': 'الفواتير', 'en': 'Bills'},
    'navSupplies': {'ar': 'المستلزمات', 'en': 'Supplies'},
    // Common
    'cancel': {'ar': 'إلغاء', 'en': 'Cancel'},
    'delete': {'ar': 'حذف', 'en': 'Delete'},
    'save': {'ar': 'حفظ', 'en': 'Save'},
    'add': {'ar': 'إضافة', 'en': 'Add'},
    'clear': {'ar': 'مسح', 'en': 'Clear'},
    'refresh': {'ar': 'تحديث', 'en': 'Refresh'},
    'reports': {'ar': 'التقارير', 'en': 'Reports'},
    'category': {'ar': 'الفئة', 'en': 'Category'},
    'date': {'ar': 'التاريخ', 'en': 'Date'},
    'amount': {'ar': 'المبلغ (£)', 'en': 'Amount (£)'},
    'total': {'ar': 'الإجمالي', 'en': 'Total'},
    'all': {'ar': 'الكل', 'en': 'All'},
    'switchToEnglish': {'ar': 'English', 'en': 'Switch to English'},
    'switchToArabic': {'ar': 'التبديل إلى العربية', 'en': 'Arabic'},
    // Home
    'monthSpent': {'ar': 'مصروف الشهر', 'en': 'Spent this month'},
    'todaySpent': {'ar': 'مصروف اليوم', 'en': 'Spent today'},
    'monthBudget': {'ar': 'ميزانية الشهر', 'en': 'Monthly budget'},
    'expensesByCategory': {
      'ar': 'المصروفات حسب الفئة',
      'en': 'Expenses by category'
    },
    'recentExpenses': {'ar': 'آخر المصروفات', 'en': 'Recent expenses'},
    'noExpensesThisMonth': {
      'ar': 'لا توجد مصروفات هذا الشهر بعد.\nاضغط على زر + لإضافة أول مصروف.',
      'en': 'No expenses this month yet.\nTap + to add your first expense.'
    },
    'noExpensesYet': {
      'ar': 'لا توجد مصروفات مسجلة بعد.',
      'en': 'No expenses recorded yet.'
    },
    // Add / edit expense
    'addExpense': {'ar': 'إضافة مصروف', 'en': 'Add expense'},
    'editExpense': {'ar': 'تعديل مصروف', 'en': 'Edit expense'},
    'enterAmount': {'ar': 'اكتب المبلغ', 'en': 'Enter the amount'},
    'enterValidAmount': {
      'ar': 'اكتب مبلغاً صحيحاً أكبر من صفر',
      'en': 'Enter a valid amount greater than zero'
    },
    'enterValidAmountShort': {
      'ar': 'اكتب مبلغاً صحيحاً',
      'en': 'Enter a valid amount'
    },
    'paymentMethod': {'ar': 'طريقة الدفع', 'en': 'Payment method'},
    'noteOptional': {'ar': 'ملاحظة (اختياري)', 'en': 'Note (optional)'},
    'noteHint': {
      'ar': 'مثال: تسوق أسبوعي من تيسكو',
      'en': 'Example: weekly shop at Tesco'
    },
    'saving': {'ar': 'جارٍ الحفظ...', 'en': 'Saving...'},
    'saveChanges': {'ar': 'حفظ التعديل', 'en': 'Save changes'},
    'saveExpense': {'ar': 'حفظ المصروف', 'en': 'Save expense'},
    // Expenses list
    'expenses': {'ar': 'المصروفات', 'en': 'Expenses'},
    'searchNotes': {'ar': 'بحث في الملاحظات', 'en': 'Search notes'},
    'noMatchingExpenses': {
      'ar': 'لا توجد مصروفات مطابقة.\nجرّب تغيير الشهر أو الفئة أو البحث.',
      'en': 'No matching expenses.\nTry changing the month, category or search.'
    },
    'deleteExpense': {'ar': 'حذف المصروف', 'en': 'Delete expense'},
    // Budget
    'monthlyBudget': {'ar': 'الميزانية الشهرية', 'en': 'Monthly budget'},
    'budgetIntro': {
      'ar': 'حدّد ميزانية لكل شهر، وسيظهر لك التقدم والتنبيه عند التجاوز.',
      'en': 'Set a budget for each month to see your progress and a warning when you go over it.'
    },
    'totalBudgetLabel': {
      'ar': 'الميزانية الإجمالية للشهر',
      'en': 'Total monthly budget'
    },
    'budgetPerCategory': {
      'ar': 'ميزانية كل فئة',
      'en': 'Budget per category'
    },
    'monthlyBudgetField': {
      'ar': 'الميزانية الشهرية (£)',
      'en': 'Monthly budget (£)'
    },
    'budgetExceeded': {
      'ar': 'تنبيه: تجاوزت هذه الميزانية!',
      'en': 'Warning: you have exceeded this budget!'
    },
    'budgetSaved': {'ar': 'تم حفظ الميزانية', 'en': 'Budget saved'},
    // Bills
    'recurringBills': {'ar': 'الفواتير المتكررة', 'en': 'Recurring bills'},
    'totalBills': {'ar': 'إجمالي الفواتير', 'en': 'Total bills'},
    'paidThisMonth': {'ar': 'المدفوع هذا الشهر', 'en': 'Paid this month'},
    'remaining': {'ar': 'المتبقي', 'en': 'Remaining'},
    'noBillsYet': {
      'ar': 'لا توجد فواتير بعد.\nاضغط على زر + لإضافة فاتورة مثل الإيجار أو الكهرباء.',
      'en': 'No bills yet.\nTap + to add a bill such as rent or electricity.'
    },
    'addBill': {'ar': 'إضافة فاتورة', 'en': 'Add bill'},
    'editBill': {'ar': 'تعديل فاتورة', 'en': 'Edit bill'},
    'billName': {'ar': 'اسم الفاتورة', 'en': 'Bill name'},
    'billNameHint': {
      'ar': 'مثال: إيجار، كهرباء، إنترنت',
      'en': 'Example: rent, electricity, internet'
    },
    'enterBillName': {'ar': 'اكتب اسم الفاتورة', 'en': 'Enter the bill name'},
    'dueDay': {
      'ar': 'يوم الاستحقاق في الشهر (1-31)',
      'en': 'Due day of the month (1-31)'
    },
    'enterDay': {'ar': 'اكتب يوماً بين 1 و 31', 'en': 'Enter a day between 1 and 31'},
    'deleteBill': {'ar': 'حذف الفاتورة', 'en': 'Delete bill'},
    'overdue': {'ar': 'متأخرة هذا الشهر', 'en': 'Overdue this month'},
    'paidSuffix': {'ar': 'مدفوعة هذا الشهر', 'en': 'Paid this month'},
    // Supplies
    'supplies': {'ar': 'مستلزمات البيت', 'en': 'Household supplies'},
    'clearPurchased': {'ar': 'مسح المشترى', 'en': 'Clear purchased'},
    'remainingToBuy': {'ar': 'المتبقي شراؤه', 'en': 'Still to buy'},
    'remainingCost': {
      'ar': 'التكلفة التقديرية المتبقية',
      'en': 'Remaining estimated cost'
    },
    'emptySupplies': {
      'ar': 'القائمة فارغة.\nاضغط على زر + لإضافة أول عنصر من مستلزمات البيت.',
      'en': 'The list is empty.\nTap + to add your first household item.'
    },
    'addItem': {'ar': 'إضافة عنصر', 'en': 'Add item'},
    'itemName': {'ar': 'اسم العنصر', 'en': 'Item name'},
    'itemNameHint': {
      'ar': 'مثال: رز، حليب، صابون',
      'en': 'Example: rice, milk, soap'
    },
    'enterItemName': {'ar': 'اكتب اسم العنصر', 'en': 'Enter the item name'},
    'quantity': {'ar': 'الكمية', 'en': 'Quantity'},
    'enterValidQuantity': {
      'ar': 'اكتب كمية صحيحة',
      'en': 'Enter a valid quantity'
    },
    'estimatedPrice': {'ar': 'السعر التقديري (£)', 'en': 'Estimated price (£)'},
    'enterValidPrice': {
      'ar': 'اكتب سعراً صحيحاً',
      'en': 'Enter a valid price'
    },
    'clearPurchasedTitle': {'ar': 'مسح المشتريات', 'en': 'Clear purchased items'},
    // Reports
    'monthlyReports': {'ar': 'التقارير الشهرية', 'en': 'Monthly reports'},
    'monthTotal': {'ar': 'إجمالي مصروفات الشهر', 'en': 'Total spent this month'},
    'noExpensesMonth': {
      'ar': 'لا توجد مصروفات في هذا الشهر.',
      'en': 'No expenses this month.'
    },
    // Settings
    'settings': {'ar': 'الإعدادات', 'en': 'Settings'},
    'settingsLanguage': {'ar': 'اللغة', 'en': 'Language'},
    'settingsTheme': {'ar': 'المظهر', 'en': 'Appearance'},
    'settingsAccent': {'ar': 'لون التطبيق', 'en': 'Accent colour'},
    'settingsAppIcon': {'ar': 'أيقونة التطبيق', 'en': 'App icon'},
    'languageArabic': {'ar': 'العربية', 'en': 'Arabic'},
    'languageEnglish': {'ar': 'الإنجليزية', 'en': 'English'},
    'themeLight': {'ar': 'فاتح', 'en': 'Light'},
    'themeDark': {'ar': 'داكن', 'en': 'Dark'},
    'themeSystem': {'ar': 'حسب النظام', 'en': 'System'},
    'accentTeal': {'ar': 'أخضر مزرق', 'en': 'Teal green'},
    'accentBlue': {'ar': 'أزرق', 'en': 'Blue'},
    'accentPurple': {'ar': 'بنفسجي', 'en': 'Purple'},
    'accentOrange': {'ar': 'برتقالي', 'en': 'Orange'},
    'iconGreen': {'ar': 'أخضر', 'en': 'Green'},
    'iconBlue': {'ar': 'أزرق', 'en': 'Blue'},
    'iconPurple': {'ar': 'بنفسجي', 'en': 'Purple'},
    'iconOrange': {'ar': 'برتقالي', 'en': 'Orange'},
    'iconChanged': {
      'ar': 'تم تغيير الأيقونة، ستظهر على الشاشة الرئيسية بعد لحظات.',
      'en': 'Icon changed — it will appear on your home screen in a moment.'
    },
    'iconChangeFailed': {
      'ar': 'لم يتغير شكل الأيقونة، جرّب مرة أخرى.',
      'en': 'The icon could not be changed, please try again.'
    },
    'iconNote': {
      'ar': 'ستتغير أيقونة التطبيق على الشاشة الرئيسية بعد لحظات، وقد تحتاج إلى إعادة تشغيل الهاتف في بعض الأجهزة.',
      'en': 'The launcher icon changes after a moment; on some devices you may need to restart the phone.'
    },
  };

  /// Look up a string by key in the current language.
  /// Falls back to Arabic, then to the key itself.
  static String t(String key, [Map<String, String>? params]) {
    var value = _values[key]?[lang] ?? _values[key]?['ar'] ?? key;
    if (params != null) {
      params.forEach((k, v) {
        value = value.replaceAll('{$k}', v);
      });
    }
    return value;
  }

  // ---------- Display-time translation of stored Arabic values ----------
  // The database always stores Arabic values; these map them to English
  // for display only. Unknown values are shown as stored.

  static const Map<String, String> _categoryEn = {
    'تسوق': 'Shopping',
    'فواتير': 'Bills',
    'إيجار': 'Rent',
    'أكل وشرب': 'Food & Drink',
    'مواصلات': 'Transport',
    'صحة': 'Health',
    'أخرى': 'Other',
  };

  static const Map<String, String> _paymentEn = {
    'كاش': 'Cash',
    'بطاقة': 'Card',
  };

  static const Map<String, String> _supplyCategoryEn = {
    'أكل': 'Food',
    'تنظيف': 'Cleaning',
    'أخرى': 'Other',
  };

  static String categoryDisplay(String stored) =>
      isArabic ? stored : (_categoryEn[stored] ?? stored);

  static String paymentDisplay(String stored) =>
      isArabic ? stored : (_paymentEn[stored] ?? stored);

  static String supplyCategoryDisplay(String stored) =>
      isArabic ? stored : (_supplyCategoryEn[stored] ?? stored);

  /// The 'الكل' (All) filter sentinel is stored internally as Arabic.
  static String allDisplay(String stored) =>
      stored == 'الكل' ? t('all') : categoryDisplay(stored);

  // ---------- Month names ----------

  static const List<String> _monthNamesAr = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  static const List<String> _monthNamesEn = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static String monthName(int year, int month) {
    final names = isArabic ? _monthNamesAr : _monthNamesEn;
    return '${names[month - 1]} $year';
  }

  // ---------- Parameterized strings ----------

  static String overBudgetBy(String amount) => isArabic
      ? 'تجاوزت الميزانية بمبلغ $amount'
      : 'Over budget by $amount';

  static String budgetRemaining(String amount) => isArabic
      ? 'المتبقي من الميزانية: $amount'
      : 'Budget remaining: $amount';

  static String spentLabel(String amount) =>
      isArabic ? 'المصروف: $amount' : 'Spent: $amount';

  static String expenseCount(int n) => isArabic
      ? 'عدد المصروفات: $n'
      : (n == 1 ? '1 expense' : '$n expenses');

  static String confirmDeleteExpense(String amount) => isArabic
      ? 'هل تريد حذف هذا المصروف ($amount)؟'
      : 'Do you want to delete this expense ($amount)?';

  static String confirmDeleteBill(String name) => isArabic
      ? 'هل تريد حذف فاتورة "$name"؟'
      : 'Do you want to delete the bill "$name"?';

  static String confirmClearPurchased(int n) => isArabic
      ? 'هل تريد مسح $n عنصر تم شراؤها؟'
      : (n == 1
          ? 'Do you want to clear 1 purchased item?'
          : 'Do you want to clear $n purchased items?');

  static String dueDayText(int day) => isArabic
      ? 'يوم $day من كل شهر'
      : 'Day $day of every month';

  static String itemsCount(int n) => isArabic
      ? '$n عنصر'
      : (n == 1 ? '1 item' : '$n items');

  static String supplySubtitle(String category, int quantity) => isArabic
      ? '$category • الكمية: $quantity'
      : '$category • Quantity: $quantity';
}
