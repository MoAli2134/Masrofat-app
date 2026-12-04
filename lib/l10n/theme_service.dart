// Theme state: light / dark / system + accent colour.
// Follows the LanguageService pattern: ValueNotifiers + persistence in the
// existing sqflite settings table. No new dependency.
import 'package:flutter/material.dart';
import '../services/database_helper.dart';

class ThemeService {
  ThemeService._();
  static final ThemeService instance = ThemeService._();

  static const String light = 'light';
  static const String dark = 'dark';
  static const String system = 'system';

  static const String teal = 'teal';
  static const String blue = 'blue';
  static const String purple = 'purple';
  static const String orange = 'orange';

  static const Map<String, Color> accents = {
    teal: Colors.teal,
    blue: Colors.blue,
    purple: Colors.purple,
    orange: Colors.orange,
  };

  final ValueNotifier<ThemeMode> themeMode =
      ValueNotifier<ThemeMode>(ThemeMode.system);
  final ValueNotifier<String> accentKey = ValueNotifier<String>(teal);

  Color get accent => accents[accentKey.value] ?? Colors.teal;

  Future<void> load() async {
    try {
      final mode = await DatabaseHelper.instance.getSetting('themeMode');
      if (mode == light) {
        themeMode.value = ThemeMode.light;
      } else if (mode == dark) {
        themeMode.value = ThemeMode.dark;
      } else {
        themeMode.value = ThemeMode.system;
      }
      final accent = await DatabaseHelper.instance.getSetting('accent');
      if (accent != null && accents.containsKey(accent)) {
        accentKey.value = accent;
      }
    } catch (_) {
      // If the database is unavailable, stay on system theme / teal.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    final value =
        mode == ThemeMode.light ? light : mode == ThemeMode.dark ? dark : system;
    try {
      await DatabaseHelper.instance.setSetting('themeMode', value);
    } catch (_) {
      // Theme still switches for this session even if saving fails.
    }
  }

  Future<void> setAccent(String key) async {
    if (!accents.containsKey(key)) return;
    accentKey.value = key;
    try {
      await DatabaseHelper.instance.setSetting('accent', key);
    } catch (_) {
      // Accent still switches for this session even if saving fails.
    }
  }
}
