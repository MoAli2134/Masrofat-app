// مسح إيصال تسوق بالكاميرا أو من المعرض ثم التعرف على نصه.
// التعرف يتم على الجهاز نفسه (ML Kit Latin script) — الإيصالات
// البريطانية بالإنجليزية، وML Kit لا يدعم الكتابة العربية أصلاً.
// لا حاجة لأي إعداد إضافي: إذن الكاميرا في AndroidManifest،
// والحزمة تطلب الإذن عند أول استخدام.
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// سبب فشل المسح، إن حدث.
enum ReceiptScanError { permission, unavailable, noText, cancelled }

/// نتيجة محاولة مسح: سطور النص أو سبب الفشل.
class ReceiptScanResult {
  final List<String>? lines;
  final ReceiptScanError? error;

  const ReceiptScanResult._({this.lines, this.error});

  factory ReceiptScanResult.ok(List<String> lines) =>
      ReceiptScanResult._(lines: lines);

  factory ReceiptScanResult.failed(ReceiptScanError error) =>
      ReceiptScanResult._(error: error);

  bool get isOk => error == null;
}

class ReceiptScanService {
  ReceiptScanService._();
  static final ReceiptScanService instance = ReceiptScanService._();

  final ImagePicker _picker = ImagePicker();

  /// يلتقط صورة إيصال (كاميرا أو معرض) ويعيد سطور النص المعترف به.
  Future<ReceiptScanResult> scan({required bool fromCamera}) async {
    XFile? file;
    try {
      file = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );
    } on PlatformException catch (e) {
      // image_picker يرمي PlatformException عند رفض الإذن.
      if (e.code.contains('denied') || e.code.contains('permission')) {
        return ReceiptScanResult.failed(ReceiptScanError.permission);
      }
      return ReceiptScanResult.failed(ReceiptScanError.unavailable);
    } catch (_) {
      return ReceiptScanResult.failed(ReceiptScanError.unavailable);
    }
    if (file == null) {
      return ReceiptScanResult.failed(ReceiptScanError.cancelled);
    }

    final recognizer =
        TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final input = InputImage.fromFilePath(file.path);
      final recognized = await recognizer.processImage(input);
      final lines = <String>[];
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          final text = line.text.trim();
          if (text.isNotEmpty) lines.add(text);
        }
      }
      if (lines.isEmpty) {
        return ReceiptScanResult.failed(ReceiptScanError.noText);
      }
      return ReceiptScanResult.ok(lines);
    } on PlatformException {
      return ReceiptScanResult.failed(ReceiptScanError.unavailable);
    } catch (_) {
      return ReceiptScanResult.failed(ReceiptScanError.unavailable);
    } finally {
      await recognizer.close();
    }
  }
}
