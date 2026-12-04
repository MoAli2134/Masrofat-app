// App icon switching (Android activity-alias) via a MethodChannel.
// The choice is saved in the sqflite settings table; the native side is
// only called when the user picks an icon in Settings — never on startup,
// so the launcher icon is never forced while the app is launching.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../services/database_helper.dart';

class IconService {
  IconService._();
  static final IconService instance = IconService._();

  /// The default (green) icon is the real MainActivity; the others are
  /// activity-aliases defined in AndroidManifest.xml.
  static const String green = 'default';
  static const String blue = 'blue';
  static const String purple = 'purple';
  static const String orange = 'orange';

  static const List<String> all = [green, blue, purple, orange];

  static const MethodChannel _channel = MethodChannel('masrofat/icon');

  final ValueNotifier<String> current = ValueNotifier<String>(green);

  /// Load the saved choice (green if nothing was saved yet).
  /// Does NOT call the native side.
  Future<void> load() async {
    try {
      final saved = await DatabaseHelper.instance.getSetting('appIcon');
      if (saved != null && all.contains(saved)) {
        current.value = saved;
      }
    } catch (_) {
      // If the database is unavailable, stay on the green icon.
    }
  }

  /// Save the choice, then ask Android to switch the launcher icon.
  /// The choice is only shown as current and saved AFTER the native
  /// call succeeds, so a failed switch can never leave the UI and
  /// storage claiming an icon that is not actually active.
  /// Returns false if the native call failed.
  Future<bool> setIcon(String key) async {
    if (!all.contains(key)) return false;
    bool ok;
    try {
      ok = await _channel.invokeMethod<bool>('setIcon', {'alias': key}) ??
          true;
    } on PlatformException catch (_) {
      return false;
    } on MissingPluginException catch (_) {
      return false;
    }
    if (!ok) return false;
    current.value = key;
    try {
      await DatabaseHelper.instance.setSetting('appIcon', key);
    } catch (_) {
      // The icon already switched; the saved choice follows next load.
    }
    return true;
  }
}
