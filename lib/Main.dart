// مصروفات البيت - تطبيق لتتبع مصروفات البيت والفواتير ومستلزمات البيت
// عربي (RTL)، العملة جنيه إسترليني £، يعمل بدون إنترنت، مكتبات مجانية فقط
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/home_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/budget_screen.dart';
import 'screens/bills_screen.dart';
import 'screens/supplies_screen.dart';

void main() {
  runApp(const MasrofatApp());
}

class MasrofatApp extends StatelessWidget {
  const MasrofatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مصروفات البيت',
      debugShowCheckedModeBanner: false,
      // واجهة عربية من اليمين لليسار
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        fontFamily: null,
      ),
      home: const MainNavigation(),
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

  static const List<Widget> _pages = [
    HomeScreen(),
    ExpensesScreen(),
    BudgetScreen(),
    BillsScreen(),
    SuppliesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'المصروفات'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'الميزانية'),
          BottomNavigationBarItem(icon: Icon(Icons.description), label: 'الفواتير'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: 'المستلزمات'),
        ],
      ),
    );
  }
}
