// Language state: current language code, toggle, and persistence.
// Persistence uses the existing sqflite database (settings table), so no
// new dependency is needed. Arabic ('ar') is the default.
import 'package:flutter/foundation.dart';
import '../services/database_helper.dart';

class LanguageService {
  LanguageService._();
  static final LanguageService instance = LanguageService._();

  static const String arabic = 'ar';
  static const String english = 'en';

  final ValueNotifier<String> code = ValueNotifier<String>(arabic);

  String get current => code.value;
  bool get isArabic => code.value == arabic;

  /// Load the saved language (Arabic if nothing was saved yet).
  Future<void> load() async {
    try {
      final saved = await DatabaseHelper.instance.getSetting('language');
      if (saved == english || saved == arabic) {
        code.value = saved!;
      }
    } catch (_) {
      // If the database is unavailable, stay on Arabic.
    }
  }

  Future<void> setLanguage(String newCode) async {
    if (newCode != arabic && newCode != english) return;
    code.value = newCode;
    try {
      await DatabaseHelper.instance.setSetting('language', newCode);
    } catch (_) {
      // Language still switches for this session even if saving fails.
    }
  }

  Future<void> toggle() => setLanguage(isArabic ? english : arabic);
}
