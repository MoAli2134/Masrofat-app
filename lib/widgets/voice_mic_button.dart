// زر ميكروفون للإدخال الصوتي داخل حقول النص.
// يحوّل الكلام إلى نص باللغة الحالية للتطبيق (عربي ar-EG / إنجليزي en-GB،
// مع الرجوع إلى ar / ar-SA أو en عند عدم توفرها على الجهاز)
// ويضيفه إلى الحقل. أثناء الاستماع تتحول الأيقونة إلى الأحمر.
// StatefulWidget حتى يُلغى الاستماع عند مغادرة الشاشة أثناء
// الاستماع، فلا يكتب أي نص في حقل تم التخلص منه.
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/voice_input_service.dart';

class VoiceMicButton extends StatefulWidget {
  final TextEditingController controller;

  const VoiceMicButton({super.key, required this.controller});

  @override
  State<VoiceMicButton> createState() => _VoiceMicButtonState();
}

class _VoiceMicButtonState extends State<VoiceMicButton> {
  @override
  void dispose() {
    // إيقاف أي استماع جارٍ حتى لا تصل نتائجه إلى شاشة غادرها المستخدم.
    VoiceInputService.instance.cancelListening();
    super.dispose();
  }

  void _showError(ScaffoldMessengerState messenger, String kind) {
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(kind == 'permission'
            ? AppStrings.t('voicePermissionDenied')
            : AppStrings.voiceErrorMessage(kind)),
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
    final base = widget.controller.text.trim();
    final result = await service.startListening(
      onResult: (text) {
        if (!mounted) return;
        widget.controller.text = base.isEmpty ? text : '$base $text';
        widget.controller.selection = TextSelection.fromPosition(
          TextPosition(offset: widget.controller.text.length),
        );
      },
      onError: (kind) => _showError(messenger, kind),
    );
    if (!mounted) return;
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
