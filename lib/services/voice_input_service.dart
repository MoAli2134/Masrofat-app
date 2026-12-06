// الإدخال الصوتي (عربي / إنجليزي) باستخدام speech_to_text.
// اللغة تتبع لغة التطبيق الحالية: ar-EG للعربية، en-GB للإنجليزية.
// لا حاجة لأي إعداد إضافي: إذن الميكروفون في AndroidManifest،
// والحزمة تطلب الإذن عند أول استخدام.
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../l10n/language_service.dart';

/// نتيجة محاولة بدء الاستماع
enum VoiceStartResult { started, unavailable, permissionDenied }

/// يحوّل رسالة خطأ المعرّف (SpeechRecognitionError.errorMsg) إلى نوع
/// مختصر يُعرض للمستخدم برسالة مناسبة لكل سبب.
/// يُستخدم contains لأن بعض المنصات تضيف نصاً حول رمز الخطأ.
String mapRecognitionError(String errorMsg) {
  final msg = errorMsg.toLowerCase();
  if (msg.contains('error_permission') ||
      msg.contains('insufficient_permissions')) {
    return 'permission';
  }
  if (msg.contains('error_no_match')) return 'no_match';
  if (msg.contains('error_speech_timeout')) return 'timeout';
  if (msg.contains('error_network') || msg.contains('error_server')) {
    return 'network';
  }
  if (msg.contains('error_audio') ||
      msg.contains('error_client') ||
      msg.contains('error_rejected')) {
    return 'audio';
  }
  return 'unavailable';
}

class VoiceInputService {
  VoiceInputService._();
  static final VoiceInputService instance = VoiceInputService._();

  final stt.SpeechToText _speech = stt.SpeechToText();
  final ValueNotifier<bool> listening = ValueNotifier<bool>(false);

  bool _initialized = false;
  void Function(String)? _onError;

  /// نوع آخر خطأ سجّله الاستماع الحالي (null إن لم يحدث خطأ).
  /// يُضبط قبل إطفاء مؤشر الاستماع حتى تقرأه الشاشة عند نهاية
  /// الاستماع وتعرض الرسالة المناسبة. يُصفَّر مع كل بدء استماع.
  String? lastErrorKind;

  /// معرّف لغة التعرف حسب لغة التطبيق الحالية
  String get localeId =>
      LanguageService.instance.isArabic ? 'ar_EG' : 'en_GB';

  /// معرّف اللغة المتاح فعلاً على الجهاز: المفضل أولاً، ثم الرجوع
  /// إلى ar / ar-SA للعربية أو en للإنجليزية عند عدم توفره.
  Future<String> _resolveLocaleId() async {
    try {
      final locales = await _speech.locales();
      final ids = locales.map((l) => l.localeId).toSet();
      if (LanguageService.instance.isArabic) {
        for (final candidate in ['ar_EG', 'ar', 'ar_SA']) {
          if (ids.contains(candidate)) return candidate;
        }
        final anyAr = ids.where((id) => id.startsWith('ar')).toList();
        if (anyAr.isNotEmpty) return anyAr.first;
      } else {
        for (final candidate in ['en_GB', 'en']) {
          if (ids.contains(candidate)) return candidate;
        }
        final anyEn = ids.where((id) => id.startsWith('en')).toList();
        if (anyEn.isNotEmpty) return anyEn.first;
      }
    } catch (_) {
      // الرجوع إلى المعرف المفضل عند تعذر قراءة اللغات المتاحة
    }
    return localeId;
  }

  Future<bool> _ensureInitialized(
      void Function(String kind) onError) async {
    _onError = onError;
    if (_initialized) return _speech.isAvailable;
    try {
      _initialized = await _speech.initialize(
        onError: (e) {
          final kind = mapRecognitionError(e.errorMsg);
          // الترتيب مهم: يُسجَّل نوع الخطأ قبل إطفاء مؤشر
          // الاستماع، لأن إطفاءه يُشعِر مستمعي الشاشة فوراً.
          lastErrorKind = kind;
          listening.value = false;
          _onError?.call(kind);
        },
        onStatus: (status) {
          if (status == 'done' ||
              status == 'notListening' ||
              status == 'doneNoResult') {
            listening.value = false;
          }
        },
      );
    } catch (_) {
      _initialized = false;
    }
    return _initialized && _speech.isAvailable;
  }

  /// يبدأ الاستماع. يعيد سبب الفشل إن لم يبدأ.
  /// onResult يُستدعى مع النص المعترف به (نتائج جزئية ثم النهائية).
  Future<VoiceStartResult> startListening({
    required void Function(String text) onResult,
    required void Function(String kind) onError,
  }) async {
    if (listening.value) {
      await stopListening();
      return VoiceStartResult.started;
    }
    lastErrorKind = null;
    final ok = await _ensureInitialized(onError);
    if (!ok) {
      if (lastErrorKind == 'permission') {
        return VoiceStartResult.permissionDenied;
      }
      return VoiceStartResult.unavailable;
    }
    final effectiveLocale = await _resolveLocaleId();
    try {
      // ملاحظة: listen() في speech_to_text 6.6.x تعيد Future<dynamic>
      // تكتمل بقيمة null، فلا يُعتمد على قيمتها المرجعة إطلاقاً:
      // فحصها بـ !started كان يرمي TypeError ويُجهض بدء الاستماع
      // بعد أن يكون المعرّف قد بدأ فعلاً على الجهاز، فيستمع
      // دون أن تعرف الشاشة، ثم ينتهي صامتاً أو برسالة عامة.
      // اكتمالها دون استثناء يعني أن المنصة قبلت طلب الاستماع.
      await _speech.listen(
        localeId: effectiveLocale,
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.dictation,
          partialResults: true,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 5),
        ),
        onResult: (r) {
          if (r.recognizedWords.trim().isNotEmpty) {
            onResult(r.recognizedWords.trim());
          }
          if (r.finalResult) listening.value = false;
        },
      );
    } on Exception catch (e) {
      listening.value = false;
      if (e.toString().contains('permission')) {
        return VoiceStartResult.permissionDenied;
      }
      return VoiceStartResult.unavailable;
    }
    listening.value = true;
    return VoiceStartResult.started;
  }

  Future<void> stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {
      // تجاهل: إيقاف مستمع غير نشط لا يضر
    }
    listening.value = false;
  }

  Future<void> cancelListening() async {
    try {
      await _speech.cancel();
    } catch (_) {
      // تجاهل
    }
    listening.value = false;
  }
}
