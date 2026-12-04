// زر ميكروفون للإدخال الصوتي داخل حقول النص.
// يحوّل الكلام إلى نص باللغة الحالية للتطبيق (عربي ar-EG / إنجليزي en-GB)
// ويضيفه إلى الحقل. أثناء الاستماع تتحول الأيقونة إلى الأحمر.
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/voice_input_service.dart';

class VoiceMicButton extends StatelessWidget {
  final TextEditingController controller;

  const VoiceMicButton({super.key, required this.controller});

  void _showError(ScaffoldMessengerState messenger, String kind) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(kind == 'permission'
            ? AppStrings.t('voicePermissionDenied')
            : AppStrings.t('voiceUnavailable')),
      ),
    );
  }

  Future<void> _toggle(BuildContext context) async {
    final service = VoiceInputService.instance;
    if (service.listening.value) {
      await service.stopListening();
      return;
    }
    // يُلتقط قبل أي await حتى لا يُستخدم context بعد فجوة غير متزامنة
    final messenger = ScaffoldMessenger.of(context);
    final base = controller.text.trim();
    final result = await service.startListening(
      onResult: (text) {
        controller.text = base.isEmpty ? text : '$base $text';
        controller.selection = TextSelection.fromPosition(
          TextPosition(offset: controller.text.length),
        );
      },
      onError: (kind) => _showError(messenger, kind),
    );
    if (result == VoiceStartResult.unavailable) {
      _showError(messenger, 'unavailable');
    } else if (result == VoiceStartResult.permissionDenied) {
      _showError(messenger, 'permission');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: VoiceInputService.instance.listening,
      builder: (context, listening, _) {
        return IconButton(
          icon: Icon(
            listening ? Icons.mic : Icons.mic_none,
            color: listening ? Colors.red : null,
          ),
          tooltip: listening
              ? AppStrings.t('voiceStop')
              : AppStrings.t('voiceTapToSpeak'),
          onPressed: () => _toggle(context),
        );
      },
    );
  }
}
