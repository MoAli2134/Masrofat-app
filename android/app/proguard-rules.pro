# Mo House — R8 / ProGuard rules.
#
# ML Kit Text Recognition loads the script-specific recognizer options
# (Chinese, Devanagari, Japanese, Korean) reflectively from
# com.google.mlkit.vision.text.TextRecognizer. The app only uses the Latin
# script (see lib/services/receipt_scan_service.dart), so those other
# script artefacts are not bundled — but R8 treats the dangling references
# as missing-class errors and fails the release build
# (minifyReleaseWithR8). Keep the ML Kit vision-text classes and silence
# the missing-class warnings for the scripts we do not ship.
-keep class com.google.mlkit.vision.text.** { *; }
-dontwarn com.google.mlkit.vision.text.**
-keep class com.google.mlkit.common.** { *; }
-dontwarn com.google.mlkit.**
