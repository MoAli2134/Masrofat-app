// "EN / ع" language toggle button for AppBars.
// Shows 'EN' while the app is in Arabic, and 'ع' while it is in English.
import 'package:flutter/material.dart';
import 'app_strings.dart';
import 'language_service.dart';

class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.instance.code,
      builder: (context, code, _) {
        final isArabic = code == LanguageService.arabic;
        return Tooltip(
          message: isArabic
              ? AppStrings.t('switchToEnglish')
              : AppStrings.t('switchToArabic'),
          child: TextButton(
            onPressed: () => LanguageService.instance.toggle(),
            child: Text(
              isArabic ? 'EN' : 'ع',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        );
      },
    );
  }
}
