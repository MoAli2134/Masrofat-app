// مصروفات البيت - تطبيق لتتبع مصروفات البيت والفواتير ومستلزمات البيت
// ثنائي اللغة: عربي (RTL، الافتراضي) وإنجليزي (LTR)، العملة جنيه إسترليني £،
// يعمل بدون إنترنت، مكتبات مجانية فقط
// الإعدادات: اللغة + المظهر (فاتح/داكن/حسب النظام) + لون التطبيق +
// أيقونة التطبيق — كلها محفوظة في قاعدة البيانات المحلية.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_strings.dart';
import 'l10n/language_service.dart';
import 'l10n/theme_service.dart';
import 'screens/home_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/budget_screen.dart';
import 'screens/bills_screen.dart';
import 'screens/supplies_screen.dart';
import 'services/icon_service.dart';
import 'services/refresh_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LanguageService.instance.load();
  await ThemeService.instance.load();
  // Loads the saved icon choice only — never applies it on startup.
  await IconService.instance.load();
  runApp(const MasrofatApp());
}

class MasrofatApp extends StatelessWidget {
  const MasrofatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        LanguageService.instance.code,
        ThemeService.instance.themeMode,
        ThemeService.instance.accentKey,
      ]),
      builder: (context, _) {
        final accent = ThemeService.instance.accent;
        return MaterialApp(
          title: AppStrings.t('appTitle'),
          debugShowCheckedModeBanner: false,
          locale: Locale(LanguageService.instance.current),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: accent,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            fontFamily: null,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: accent,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
            fontFamily: null,
          ),
          themeMode: ThemeService.instance.themeMode.value,
          home: MainNavigation(),
        );
      },
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // تُبنى الصفحات من جديد عند كل إعادة بناء، حتى تعيد كل شاشة
    // قراءة اللغة الحالية عبر AppStrings.t عند تبديل اللغة.
    // العناصر (State) نفسها تُحفَظ لأن النوع والموقع في الشجرة
    // لم يتغيّرا، فيبقى التبويب المفتوح وبياناته كما هي.
    final pages = <Widget>[
      HomeScreen(),
      ExpensesScreen(),
      BudgetScreen(),
      BillsScreen(),
      SuppliesScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        onTap: (i) {
          setState(() => _index = i);
          // The newly selected tab reloads its data from the database,
          // so totals edited on another tab are never stale.
          RefreshService.instance.requestRefresh();
        },
        items: [
          BottomNavigationBarItem(
              icon: const Icon(Icons.home),
              label: AppStrings.t('navHome')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.receipt_long),
              label: AppStrings.t('navExpenses')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.account_balance_wallet),
              label: AppStrings.t('navBudget')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.description),
              label: AppStrings.t('navBills')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.shopping_cart),
              label: AppStrings.t('navSupplies')),
        ],
      ),
    );
  }
}
