// Central localization for the household expenses app.
// Arabic ('ar') is the default language; English ('en') is the second language.
// All user-visible strings live here — no Arabic/English text is hardcoded
// in the screens. Stored data (categories, payment methods, supply
// categories) stays in Arabic in the database and is translated here
// only at display time.
import '../models/models.dart';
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
    'enterAmount': {'ar': 'أدخل المبلغ', 'en': 'Enter the amount'},
    'enterValidAmount': {
      'ar': 'أدخل مبلغًا صحيحًا أكبر من صفر',
      'en': 'Enter a valid amount greater than zero'
    },
    'enterValidAmountShort': {
      'ar': 'أدخل مبلغًا صحيحًا',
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
    'saveFailed': {
      'ar': 'تعذّر حفظ المصروف، حاول مرة أخرى.',
      'en': 'Could not save the expense, please try again.'
    },
    'savedInMonth': {
      'ar': 'تم حفظ المصروف في شهر {month}.',
      'en': 'Expense saved in {month}.'
    },
    // Expenses list
    'expenses': {'ar': 'المصروفات', 'en': 'Expenses'},
    'searchNotes': {'ar': 'بحث في الملاحظات', 'en': 'Search notes'},
    'noMatchingExpenses': {
      'ar': 'لا توجد مصروفات مطابقة.\nحاول تغيير الشهر أو الفئة أو البحث.',
      'en': 'No matching expenses.\nTry changing the month, category or search.'
    },
    'deleteExpense': {'ar': 'حذف المصروف', 'en': 'Delete expense'},
    // Budget
    'monthlyBudget': {'ar': 'الميزانية الشهرية', 'en': 'Monthly budget'},
    'budgetIntro': {
      'ar': 'الميزانية المحددة هنا تسري على كل شهر حتى تغيّرها.',
      'en': 'The budget you set here applies every month until you change it.'
    },
    'totalBudgetLabel': {
      'ar': 'الميزانية الإجمالية للشهر',
      'en': 'Total monthly budget'
    },
    'budgetPerCategory': {'ar': 'ميزانية كل فئة', 'en': 'Budget per category'},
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
      'ar':
          'لا توجد فواتير بعد.\nاضغط على زر + لإضافة فاتورة مثل الإيجار أو الكهرباء.',
      'en': 'No bills yet.\nTap + to add a bill such as rent or electricity.'
    },
    'addBill': {'ar': 'إضافة فاتورة', 'en': 'Add bill'},
    'editBill': {'ar': 'تعديل فاتورة', 'en': 'Edit bill'},
    'billName': {'ar': 'اسم الفاتورة', 'en': 'Bill name'},
    'billNameHint': {
      'ar': 'مثال: إيجار، كهرباء، إنترنت',
      'en': 'Example: rent, electricity, internet'
    },
    'enterBillName': {'ar': 'أدخل اسم الفاتورة', 'en': 'Enter the bill name'},
    'dueDay': {
      'ar': 'يوم الاستحقاق في الشهر (1-31)',
      'en': 'Due day of the month (1-31)'
    },
    'enterDay': {
      'ar': 'أدخل يومًا بين 1 و 31',
      'en': 'Enter a day between 1 and 31'
    },
    'deleteBill': {'ar': 'حذف الفاتورة', 'en': 'Delete bill'},
    'overdue': {'ar': 'متأخرة هذا الشهر', 'en': 'Overdue this month'},
    'paidSuffix': {'ar': 'مدفوعة هذا الشهر', 'en': 'Paid this month'},
    // Supplies
    'supplies': {'ar': 'مستلزمات البيت', 'en': 'Household supplies'},
    'clearPurchased': {'ar': 'مسح العناصر المشتراة', 'en': 'Clear purchased'},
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
      'ar': 'مثال: أرز، حليب، صابون',
      'en': 'Example: rice, milk, soap'
    },
    'enterItemName': {'ar': 'أدخل اسم العنصر', 'en': 'Enter the item name'},
    'quantity': {'ar': 'الكمية', 'en': 'Quantity'},
    'enterValidQuantity': {
      'ar': 'أدخل كمية صحيحة',
      'en': 'Enter a valid quantity'
    },
    'estimatedPrice': {'ar': 'السعر التقديري (£)', 'en': 'Estimated price (£)'},
    'enterValidPrice': {'ar': 'أدخل سعرًا صحيحًا', 'en': 'Enter a valid price'},
    'clearPurchasedTitle': {
      'ar': 'مسح المشتريات',
      'en': 'Clear purchased items'
    },
    // Receipt scan
    'scanReceipt': {'ar': 'مسح إيصال', 'en': 'Scan receipt'},
    'takePhoto': {'ar': 'التقاط صورة', 'en': 'Take photo'},
    'chooseFromGallery': {
      'ar': 'اختيار من المعرض',
      'en': 'Choose from gallery'
    },
    'scanPermissionDenied': {
      'ar': 'تم رفض إذن الكاميرا. فعّله من إعدادات الهاتف لمسح الإيصالات.',
      'en':
          'Camera permission was denied. Enable it in your phone settings to scan receipts.'
    },
    'scanUnavailable': {
      'ar': 'تعذّر مسح الإيصال. حاول مرة أخرى.',
      'en': 'Could not scan the receipt. Please try again.'
    },
    'scanNoText': {
      'ar': 'لم يتم العثور على نص في الصورة. حاول التقاط صورة أوضح.',
      'en': 'No text was found in the image. Try a clearer photo.'
    },
    'scanningReceipt': {'ar': 'جارٍ مسح الإيصال…', 'en': 'Scanning receipt…'},
    'reviewReceipt': {'ar': 'مراجعة الإيصال', 'en': 'Review receipt'},
    'reviewReceiptHint': {
      'ar':
          'راجع العناصر قبل الحفظ. يمكنك تعديل الاسم أو القسم أو السعر، أو إلغاء تحديد أي عنصر.',
      'en':
          'Check the items before saving. You can edit the name, section or price, or uncheck any item.'
    },
    'checkItem': {'ar': 'تحقق من هذا العنصر', 'en': 'Check this item'},
    'noReceiptItems': {
      'ar': 'لم يتم العثور على عناصر في الإيصال.',
      'en': 'No items were found on the receipt.'
    },
    'receiptTotal': {'ar': 'الإجمالي', 'en': 'Total'},
    'saveItems': {'ar': 'حفظ العناصر', 'en': 'Save items'},
    // Bank statement import (Lloyds PDF / CSV)
    'importBankStatement': {
      'ar': 'استيراد كشف حساب بنكي',
      'en': 'Import bank statement'
    },
    'importBankStatementHint': {
      'ar':
          'اختر ملف كشف حساب PDF أو CSV، مثل كشف Lloyds، وسيُسجَّل إنفاقك بعد المراجعة.',
      'en':
          'Choose a PDF or CSV statement file, such as a Lloyds statement, and your spending will be recorded after review.'
    },
    'reviewBankStatement': {
      'ar': 'مراجعة كشف الحساب',
      'en': 'Review bank statement'
    },
    'reviewBankStatementHint': {
      'ar':
          'راجع المعاملات قبل الاستيراد. يمكنك تغيير فئة أي معاملة أو إلغاء تحديدها، ولن يُحفظ شيء قبل الضغط على «استيراد».',
      'en':
          'Check the transactions before importing. You can change any category or uncheck a transaction; nothing is saved until you tap Import.'
    },
    'importAction': {'ar': 'استيراد', 'en': 'Import'},
    'bankAlreadyImported': {'ar': 'مستوردة من قبل', 'en': 'Already imported'},
    'bankImportEmptyFile': {
      'ar': 'الملف فارغ أو لا يحتوي على نص يمكن قراءته.',
      'en': 'The file is empty or contains no readable text.'
    },
    'bankImportUnrecognised': {
      'ar':
          'لم يتم التعرف على صيغة هذا الملف ككشف حساب. جرّب ملف PDF أو CSV صادراً من البنك مباشرة.',
      'en':
          'This file was not recognised as a bank statement. Try a PDF or CSV exported directly from your bank.'
    },
    'bankImportNoSpending': {
      'ar': 'لم يتم العثور على معاملات إنفاق في هذا الملف.',
      'en': 'No spending transactions were found in this file.'
    },
    'bankImportFailed': {
      'ar': 'تعذّر استيراد كشف الحساب. حاول مرة أخرى.',
      'en': 'Could not import the bank statement. Please try again.'
    },
    'bankImportNoText': {
      'ar':
          'تعذّرت قراءة أي نص من ملف PDF هذا. قد يكون صورة ممسوحة ضوئياً؛ جرّب تنزيل الكشف مرة أخرى من تطبيق البنك.',
      'en':
          "Couldn't read any text from this PDF. It may be a scanned image; try downloading the statement again from your bank app."
    },
    'bankDiagnosticTitle': {
      'ar': 'تفاصيل التشخيص',
      'en': 'Diagnostic details'
    },
    'bankDiagnosticHint': {
      'ar':
          'الأرقام مخفية بنقاط، فيمكنك تصوير هذه التفاصيل وإرسالها بأمان.',
      'en':
          'Digits are hidden with dots, so you can safely screenshot and share these details.'
    },
    'bankDiagnosticFileType': {'ar': 'نوع الملف', 'en': 'File type'},
    'bankDiagnosticLines': {
      'ar': 'الأسطر المستخرجة',
      'en': 'Lines extracted'
    },
    'bankDiagnosticDateLines': {
      'ar': 'أسطر فيها تاريخ',
      'en': 'Lines with a date'
    },
    'bankDiagnosticAmountLines': {
      'ar': 'أسطر فيها مبلغ',
      'en': 'Lines with an amount'
    },
    'bankDiagnosticUnparsed': {
      'ar': 'أسطر لم تُحلَّل',
      'en': 'Lines not recognised'
    },
    'bankDiagnosticCredits': {
      'ar': 'معاملات واردة وُجدت',
      'en': 'Money-in transactions found'
    },
    'bankDiagnosticSpending': {
      'ar': 'معاملات إنفاق وُجدت',
      'en': 'Spending transactions found'
    },
    'bankDiagnosticFallback': {
      'ar': 'أُعيد بناء المعاملات من أعمدة الكشف.',
      'en': 'Transactions were rebuilt from the statement columns.'
    },
    'bankDiagnosticBlockFallback': {
      'ar': 'أُعيد بناء المعاملات من كتل أسطر الكشف.',
      'en': 'Transactions were rebuilt from statement row blocks.'
    },
    'bankDiagnosticSample': {
      'ar': 'أسطر المعاملات (الأرقام مخفية)',
      'en': 'Transaction lines (digits hidden)'
    },
    'bankCopyDiagnostic': {'ar': 'نسخ التشخيص', 'en': 'Copy diagnostic'},
    'bankDiagnosticCopied': {
      'ar': 'تم نسخ التشخيص.',
      'en': 'Diagnostic copied.'
    },
    'ok': {'ar': 'حسناً', 'en': 'OK'},
    // Reports
    'monthlyReports': {'ar': 'التقارير الشهرية', 'en': 'Monthly reports'},
    'monthTotal': {
      'ar': 'إجمالي مصروفات الشهر',
      'en': 'Total spent this month'
    },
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
      'ar': 'لم يتغير شكل الأيقونة، حاول مرة أخرى.',
      'en': 'The icon could not be changed, please try again.'
    },
    'iconNote': {
      'ar':
          'ستتغير أيقونة التطبيق على الشاشة الرئيسية بعد لحظات، وقد تحتاج إلى إعادة تشغيل الهاتف في بعض الأجهزة.',
      'en':
          'The launcher icon changes after a moment; on some devices you may need to restart the phone.'
    },
    // Voice input
    'voiceUnavailable': {
      'ar': 'التعرف على الصوت غير متاح على هذا الجهاز',
      'en': 'Speech recognition is not available on this device'
    },
    'voicePermissionDenied': {
      'ar':
          'تم رفض إذن الميكروفون. فعّله من إعدادات الهاتف لاستخدام الإدخال الصوتي.',
      'en':
          'Microphone permission was denied. Enable it in your phone settings to use voice input.'
    },
    // أسباب محددة لفشل التعرف على الصوت (تظهر في نافذة "لم أفهم")
    'voiceErrorNoMatch': {
      'ar': 'لم أسمع شيئاً واضحاً. تحدث بوضوح بعد الضغط مباشرة، في جملة واحدة.',
      'en':
          'I didn’t hear anything clearly. Speak clearly right after tapping, in one sentence.'
    },
    'voiceErrorTimeout': {
      'ar': 'انتهت مهلة الاستماع قبل أن تتحدث. اضغط وتحدث فوراً.',
      'en': 'Listening timed out before you spoke. Tap and speak right away.'
    },
    'voiceErrorNetwork': {
      'ar':
          'التعرف على الصوت يحتاج إلى الإنترنت. تحقق من الاتصال وحاول مجدداً.',
      'en':
          'Speech recognition needs an internet connection. Check your connection and try again.'
    },
    'voiceErrorAudio': {
      'ar':
          'الميكروفون مشغول أو غير متاح. أغلق التطبيقات الأخرى التي تستخدم الميكروفون وحاول مجدداً.',
      'en':
          'The microphone is busy or unavailable. Close other apps using the microphone and try again.'
    },
    'voiceTapToSpeak': {'ar': 'اضغط للتحدث', 'en': 'Tap to speak'},
    'voiceStop': {'ar': 'إيقاف الاستماع', 'en': 'Stop listening'},
    // Voice commands from the Home screen
    'voiceCommandTitle': {'ar': 'أمر صوتي', 'en': 'Voice command'},
    'voiceCommandHint': {
      'ar':
          'تحدث لإضافة فاتورة أو عنصر، مثال: «فاتورة كهرباء 100 باوند» أو «أضف تفاح»',
      'en':
          'Speak to add a bill or an item, e.g. “Electricity bill 100 pounds” or “Add apples”'
    },
    'voiceSpeakNow': {'ar': 'تحدث الآن…', 'en': 'Speak now…'},
    'voiceListening': {'ar': 'جارٍ الاستماع…', 'en': 'Listening…'},
    'voiceHeard': {'ar': 'سمعت:', 'en': 'Heard:'},
    'voiceNotUnderstood': {
      'ar': 'لم أفهم الأمر',
      'en': 'I didn’t understand that'
    },
    'voiceNotUnderstoodHint': {
      'ar': 'جرّب أن تقول مثلاً:',
      'en': 'Try saying, for example:'
    },
    'voiceExampleBill': {
      'ar': '«فاتورة كهرباء 100 باوند»',
      'en': '“Electricity bill 100 pounds”'
    },
    'voiceExampleBillDay': {
      'ar': '«فاتورة إنترنت 50 باوند يوم 15»',
      'en': '“Internet bill 50 pounds on day 15”'
    },
    'voiceExampleSupply': {'ar': '«أضف تفاح»', 'en': '“Add apples”'},
    'voiceTryAgain': {'ar': 'إعادة المحاولة', 'en': 'Try again'},
    'voiceConfirmBill': {'ar': 'تأكيد الفاتورة', 'en': 'Confirm bill'},
    'voiceConfirmSupply': {'ar': 'تأكيد العنصر', 'en': 'Confirm item'},
    'voiceBillSaved': {'ar': 'تم حفظ الفاتورة', 'en': 'Bill saved'},
    'voiceSupplySaved': {
      'ar': 'تمت إضافة العنصر إلى قائمة المستلزمات',
      'en': 'Item added to the shopping list'
    },
    // Supplies sections / items
    'section': {'ar': 'القسم', 'en': 'Section'},
    'chooseFromList': {'ar': 'اختر من القائمة', 'en': 'Choose from the list'},
    'addCustomItem': {'ar': 'إضافة عنصر جديد', 'en': 'Add a custom item'},
    'addCustomSection': {'ar': 'إضافة قسم جديد', 'en': 'Add a new section'},
    'sectionNameAr': {
      'ar': 'اسم القسم بالعربية',
      'en': 'Section name in Arabic'
    },
    'sectionNameEn': {
      'ar': 'اسم القسم بالإنجليزية',
      'en': 'Section name in English'
    },
    'itemNameAr': {'ar': 'اسم العنصر بالعربية', 'en': 'Item name in Arabic'},
    'itemNameEn': {
      'ar': 'اسم العنصر بالإنجليزية',
      'en': 'Item name in English'
    },
    'enterSectionName': {
      'ar': 'أدخل اسم القسم',
      'en': 'Enter the section name'
    },
    'noItemsInSection': {
      'ar': 'لا توجد عناصر في هذا القسم بعد',
      'en': 'No items in this section yet'
    },
    // Bill types
    'billType': {'ar': 'نوع الفاتورة', 'en': 'Bill type'},
    'addCustomBillType': {
      'ar': 'إضافة نوع فاتورة جديد',
      'en': 'Add a custom bill type'
    },
    'billTypeNameAr': {'ar': 'اسم النوع بالعربية', 'en': 'Type name in Arabic'},
    'billTypeNameEn': {
      'ar': 'اسم النوع بالإنجليزية',
      'en': 'Type name in English'
    },
    'enterTypeName': {'ar': 'أدخل اسم النوع', 'en': 'Enter the type name'},
    // Rename / delete / reset
    'deleteSection': {'ar': 'حذف القسم', 'en': 'Delete section'},
    'deleteItem': {'ar': 'حذف العنصر', 'en': 'Delete item'},
    'deleteBillType': {'ar': 'حذف نوع الفاتورة', 'en': 'Delete bill type'},
    'resetName': {'ar': 'إعادة الاسم الأصلي', 'en': 'Reset to original name'},
    'deleted': {'ar': 'تم الحذف', 'en': 'Deleted'},
    'nameReset': {
      'ar': 'تمت إعادة الاسم الأصلي',
      'en': 'Name reset to original'
    },
    'confirmDeleteSection': {
      'ar': 'هل تريد حذف القسم "{name}"؟ ستُنقل عناصره إلى قسم "أخرى".',
      'en': 'Delete the section "{name}"? Its items will move to "Other".'
    },
    'confirmDeleteItem': {
      'ar': 'هل تريد حذف العنصر "{name}" من القائمة؟',
      'en': 'Delete "{name}" from the list?'
    },
    'confirmDeleteBillType': {
      'ar':
          'هل تريد حذف نوع الفاتورة "{name}"؟ ستصبح الفواتير التي تستخدمه من نوع "أخرى".',
      'en': 'Delete the bill type "{name}"? Bills using it will become "Other".'
    },
    'renameSection': {'ar': 'إعادة تسمية القسم', 'en': 'Rename section'},
    'renameItem': {'ar': 'إعادة تسمية العنصر', 'en': 'Rename item'},
    'renameBillType': {
      'ar': 'إعادة تسمية نوع الفاتورة',
      'en': 'Rename bill type'
    },
    'renamed': {'ar': 'تمت إعادة التسمية', 'en': 'Renamed'},
    'renameHint': {
      'ar': 'اضغط مطولًا على عنصر لإعادة تسميته',
      'en': 'Long-press an item to rename it'
    },
    'enterName': {'ar': 'أدخل الاسم', 'en': 'Enter the name'},
    'nameAr': {'ar': 'الاسم بالعربية', 'en': 'Name in Arabic'},
    'nameEn': {'ar': 'الاسم بالإنجليزية', 'en': 'Name in English'},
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

  /// رسالة مناسبة لنوع خطأ التعرف على الصوت (انظر
  /// mapRecognitionError في voice_input_service.dart).
  static String voiceErrorMessage(String kind) {
    switch (kind) {
      case 'no_match':
        return t('voiceErrorNoMatch');
      case 'timeout':
        return t('voiceErrorTimeout');
      case 'network':
        return t('voiceErrorNetwork');
      case 'audio':
        return t('voiceErrorAudio');
      default:
        return t('voiceUnavailable');
    }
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
    'أكل': 'Other',
    'تنظيف': 'Cleaning',
    'أخرى': 'Other',
  };

  /// أسماء أقسام المستلزمات بكلتا اللغتين (مفاتيح ثابتة)
  static const Map<String, Map<String, String>> _supplySectionNames = {
    'fruits': {'ar': 'فواكه', 'en': 'Fruits'},
    'vegetables': {'ar': 'خضروات', 'en': 'Vegetables'},
    'meat': {'ar': 'لحوم', 'en': 'Meat'},
    'poultry': {'ar': 'دواجن', 'en': 'Poultry'},
    'dairy': {'ar': 'ألبان وأجبان', 'en': 'Dairy & Cheese'},
    'bakery': {'ar': 'مخبوزات', 'en': 'Bakery'},
    'drinks': {'ar': 'مشروبات', 'en': 'Drinks'},
    'cleaning': {'ar': 'تنظيف', 'en': 'Cleaning'},
    'other': {'ar': 'أخرى', 'en': 'Other'},
  };

  /// أسماء أنواع الفواتير بكلتا اللغتين (مفاتيح ثابتة)
  static const Map<String, Map<String, String>> _billTypeNames = {
    'water': {'ar': 'ماء', 'en': 'Water'},
    'electricity': {'ar': 'كهرباء', 'en': 'Electricity / Energy'},
    'gas': {'ar': 'غاز', 'en': 'Gas'},
    'rent': {'ar': 'إيجار', 'en': 'Rent'},
    'council_tax': {'ar': 'ضريبة المجلس', 'en': 'Council Tax'},
    'internet': {'ar': 'إنترنت', 'en': 'Internet'},
    'phone': {'ar': 'هاتف', 'en': 'Phone'},
    'insurance': {'ar': 'تأمين', 'en': 'Insurance'},
    'tv_licence': {'ar': 'رخصة التلفاز', 'en': 'TV Licence'},
    'other': {'ar': 'أخرى', 'en': 'Other'},
  };

  /// عرض القيم المخزنة بالعربية الفصحى: القيم المخزنة نفسها لا تتغير
  /// (لتبقى الفواتير والمصروفات القديمة مرتبطة بها)، بل تُعرض فقط
  /// بصياغة فصحى، مثل 'أكل وشرب' -> 'طعام وشراب' و'كاش' -> 'نقدًا'.
  static const Map<String, String> _categoryAr = {
    'أكل وشرب': 'طعام وشراب',
  };

  static const Map<String, String> _paymentAr = {
    'كاش': 'نقدًا',
  };

  static String categoryDisplay(String stored) => isArabic
      ? (_categoryAr[stored] ?? stored)
      : (_categoryEn[stored] ?? stored);

  static String paymentDisplay(String stored) => isArabic
      ? (_paymentAr[stored] ?? stored)
      : (_paymentEn[stored] ?? stored);

  /// تجاوز إعادة تسمية عنصر جاهز، إن وُجد، بالاسم المعروض.
  static String _overrideDisplay(
      Map<String, NameOverride>? overrides, String kind, String key) {
    final o = overrides?['$kind:$key'];
    return o == null ? '' : o.displayName(isArabic);
  }

  /// اسم قسم مستلزمات جاهز أو مخصص، مع مراعاة تجاوز إعادة التسمية.
  static String presetSectionName(String key,
      {Map<String, NameOverride>? overrides}) {
    final renamed = _overrideDisplay(overrides, 'section', key);
    if (renamed.isNotEmpty) return renamed;
    final mapped = _supplySectionNames[key];
    if (mapped != null) return mapped[lang] ?? mapped['ar']!;
    return key;
  }

  /// اسم عنصر مستلزمات جاهز، مع مراعاة تجاوز إعادة التسمية.
  static String presetItemName(String sectionKey, String itemKey,
      {Map<String, NameOverride>? overrides}) {
    final renamed =
        _overrideDisplay(overrides, 'supply_item', '$sectionKey:$itemKey');
    if (renamed.isNotEmpty) return renamed;
    return '';
  }

  /// اسم قسم المستلزمات للعرض. يتعامل مع المفاتيح الجديدة
  /// والقيم العربية القديمة والأقسام المخصصة وتجاوز إعادة التسمية.
  static String supplySectionDisplay(String stored,
      {List<CustomSupplySection>? customSections,
      Map<String, NameOverride>? overrides}) {
    final renamed = _overrideDisplay(overrides, 'section', stored);
    if (renamed.isNotEmpty) return renamed;
    if (customSections != null) {
      for (final s in customSections) {
        if (s.key == stored) return s.displayName(isArabic);
      }
    }
    final mapped = _supplySectionNames[stored];
    if (mapped != null) return mapped[lang] ?? mapped['ar']!;
    // قيم عربية قديمة لم تُهاجَر بعد
    if (isArabic) return _categoryAr[stored] ?? stored;
    return _supplyCategoryEn[stored] ?? stored;
  }

  /// اسم نوع الفاتورة للعرض (جاهز أو مخصص)، مع تجاوز إعادة التسمية.
  static String billTypeDisplay(String stored,
      {List<CustomBillType>? customTypes,
      Map<String, NameOverride>? overrides}) {
    final renamed = _overrideDisplay(overrides, 'bill_type', stored);
    if (renamed.isNotEmpty) return renamed;
    if (customTypes != null) {
      for (final t in customTypes) {
        if (t.key == stored) return t.displayName(isArabic);
      }
    }
    final mapped = _billTypeNames[stored];
    if (mapped != null) return mapped[lang] ?? mapped['ar']!;
    return stored;
  }

  /// اسم نوع فاتورة جاهز باللغتين، مع مراعاة تجاوز إعادة التسمية.
  static ({String ar, String en}) billTypeNames(String key,
      {Map<String, NameOverride>? overrides}) {
    final o = overrides?['bill_type:$key'];
    if (o != null) return (ar: o.nameAr, en: o.nameEn);
    final m = _billTypeNames[key];
    if (m != null) return (ar: m['ar']!, en: m['en']!);
    return (ar: key, en: key);
  }

  /// The 'الكل' (All) filter sentinel is stored internally as Arabic.
  static String allDisplay(String stored) =>
      stored == 'الكل' ? t('all') : categoryDisplay(stored);

  // ---------- Month names ----------

  static const List<String> _monthNamesAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _monthNamesEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String monthName(int year, int month) {
    final names = isArabic ? _monthNamesAr : _monthNamesEn;
    return '${names[month - 1]} $year';
  }

  // ---------- Parameterized strings ----------

  static String overBudgetBy(String amount) =>
      isArabic ? 'تجاوزت الميزانية بمبلغ $amount' : 'Over budget by $amount';

  static String budgetRemaining(String amount) =>
      isArabic ? 'المتبقي من الميزانية: $amount' : 'Budget remaining: $amount';

  static String spentLabel(String amount) =>
      isArabic ? 'المصروف: $amount' : 'Spent: $amount';

  static String expenseCount(int n) =>
      isArabic ? 'عدد المصروفات: $n' : (n == 1 ? '1 expense' : '$n expenses');

  static String confirmDeleteExpense(String amount) => isArabic
      ? 'هل تريد حذف هذا المصروف ($amount)؟'
      : 'Do you want to delete this expense ($amount)?';

  static String confirmDeleteBill(String name) => isArabic
      ? 'هل تريد حذف فاتورة "$name"؟'
      : 'Do you want to delete the bill "$name"?';

  static String confirmClearPurchased(int n) => isArabic
      ? 'هل تريد حذف $n من العناصر المشتراة؟'
      : (n == 1
          ? 'Do you want to clear 1 purchased item?'
          : 'Do you want to clear $n purchased items?');

  static String dueDayText(int day) =>
      isArabic ? 'يوم $day من كل شهر' : 'Day $day of every month';

  static String itemsCount(int n) =>
      isArabic ? '$n عنصر' : (n == 1 ? '1 item' : '$n items');

  static String scannedItemsAdded(int n) => isArabic
      ? 'تمت إضافة $n من العناصر المشتراة.'
      : (n == 1 ? 'Added 1 purchased item.' : 'Added $n purchased items.');

  /// ملخص مراجعة كشف الحساب: للاستيراد / مكررة / واردة متجاهلة،
  /// وأسطر غير محللة إن وُجدت.
  static String bankImportSummary({
    required int toImport,
    required int duplicates,
    required int creditsIgnored,
    required int malformed,
  }) {
    final parts = isArabic
        ? <String>[
            '$toImport للاستيراد',
            '$duplicates مكررة ستُتخطى',
            '$creditsIgnored واردة ستُتجاهل',
            if (malformed > 0) '$malformed لم تُحلَّل',
          ]
        : <String>[
            '$toImport to import',
            '$duplicates duplicates skipped',
            '$creditsIgnored credits ignored',
            if (malformed > 0) '$malformed not recognised',
          ];
    return parts.join(isArabic ? ' • ' : ' • ');
  }

  static String bankImportedCount(int n) => isArabic
      ? 'تم استيراد $n من المعاملات.'
      : (n == 1 ? 'Imported 1 transaction.' : 'Imported $n transactions.');

  static String supplySubtitle(String category, int quantity) => isArabic
      ? '$category • الكمية: $quantity'
      : '$category • Quantity: $quantity';
}
