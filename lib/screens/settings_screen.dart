// Settings screen: language, theme (light/dark/system), accent colour
// and launcher app icon. All strings are localized via AppStrings.
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/language_service.dart';
import '../l10n/theme_service.dart';
import '../services/bank_statement_import_flow.dart';
import '../services/icon_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _changingIcon = false;

  static const List<({String key, Color color, String labelKey})> _accents = [
    (key: ThemeService.teal, color: Colors.teal, labelKey: 'accentTeal'),
    (key: ThemeService.blue, color: Colors.blue, labelKey: 'accentBlue'),
    (key: ThemeService.purple, color: Colors.purple, labelKey: 'accentPurple'),
    (key: ThemeService.orange, color: Colors.orange, labelKey: 'accentOrange'),
  ];

  static const List<({String key, String asset, String labelKey})> _icons = [
    (
      key: IconService.green,
      asset: 'assets/icons/icon_green.png',
      labelKey: 'iconGreen'
    ),
    (
      key: IconService.blue,
      asset: 'assets/icons/icon_blue.png',
      labelKey: 'iconBlue'
    ),
    (
      key: IconService.purple,
      asset: 'assets/icons/icon_purple.png',
      labelKey: 'iconPurple'
    ),
    (
      key: IconService.orange,
      asset: 'assets/icons/icon_orange.png',
      labelKey: 'iconOrange'
    ),
  ];

  Future<void> _pickIcon(String key) async {
    if (_changingIcon) return;
    setState(() => _changingIcon = true);
    final ok = await IconService.instance.setIcon(key);
    if (!mounted) return;
    setState(() => _changingIcon = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.t(ok ? 'iconChanged' : 'iconChangeFailed'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t('settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle(AppStrings.t('importBankStatement')),
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_balance),
              title: Text(AppStrings.t('importBankStatement')),
              subtitle: Text(AppStrings.t('importBankStatementHint')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => pickAndImportBankStatement(context),
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(AppStrings.t('settingsLanguage')),
          Card(
            child: ValueListenableBuilder<String>(
              valueListenable: LanguageService.instance.code,
              builder: (context, code, _) {
                return Column(
                  children: [
                    RadioListTile<String>(
                      title: Text(AppStrings.t('languageArabic')),
                      value: LanguageService.arabic,
                      groupValue: code,
                      onChanged: (v) {
                        if (v != null) LanguageService.instance.setLanguage(v);
                      },
                    ),
                    RadioListTile<String>(
                      title: Text(AppStrings.t('languageEnglish')),
                      value: LanguageService.english,
                      groupValue: code,
                      onChanged: (v) {
                        if (v != null) LanguageService.instance.setLanguage(v);
                      },
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(AppStrings.t('settingsTheme')),
          Card(
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: ThemeService.instance.themeMode,
              builder: (context, mode, _) {
                return Column(
                  children: [
                    RadioListTile<ThemeMode>(
                      title: Text(AppStrings.t('themeLight')),
                      value: ThemeMode.light,
                      groupValue: mode,
                      onChanged: (v) {
                        if (v != null) ThemeService.instance.setThemeMode(v);
                      },
                    ),
                    RadioListTile<ThemeMode>(
                      title: Text(AppStrings.t('themeDark')),
                      value: ThemeMode.dark,
                      groupValue: mode,
                      onChanged: (v) {
                        if (v != null) ThemeService.instance.setThemeMode(v);
                      },
                    ),
                    RadioListTile<ThemeMode>(
                      title: Text(AppStrings.t('themeSystem')),
                      value: ThemeMode.system,
                      groupValue: mode,
                      onChanged: (v) {
                        if (v != null) ThemeService.instance.setThemeMode(v);
                      },
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(AppStrings.t('settingsAccent')),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: ValueListenableBuilder<String>(
                valueListenable: ThemeService.instance.accentKey,
                builder: (context, selected, _) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: _accents.map((a) {
                      final isSelected = a.key == selected;
                      return Expanded(
                        child: InkWell(
                          onTap: () => ThemeService.instance.setAccent(a.key),
                          borderRadius: BorderRadius.circular(28),
                          child: Column(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: a.color,
                                  shape: BoxShape.circle,
                                  border: isSelected
                                      ? Border.all(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          width: 3,
                                        )
                                      : null,
                                ),
                                child: isSelected
                                    ? const Icon(Icons.check,
                                        color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppStrings.t(a.labelKey),
                                style: const TextStyle(fontSize: 12),
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(AppStrings.t('settingsAppIcon')),
          Card(
            child: ValueListenableBuilder<String>(
              valueListenable: IconService.instance.current,
              builder: (context, selected, _) {
                return Column(
                  children: _icons.map((icon) {
                    final isSelected = icon.key == selected;
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          icon.asset,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      ),
                      title: Text(AppStrings.t(icon.labelKey)),
                      trailing: _changingIcon
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : (isSelected
                              ? Icon(
                                  Icons.check_circle,
                                  color: Theme.of(context).colorScheme.primary,
                                )
                              : null),
                      onTap: () => _pickIcon(icon.key),
                    );
                  }).toList(),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t('iconNote'),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }
}
