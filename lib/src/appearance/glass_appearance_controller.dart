import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'glass_appearance.dart';

/// Holds the user's [GlassAppearance] and saves it with SharedPreferences.
///
/// ```dart
/// final glass = await GlassAppearanceController.load();
/// runApp(MyApp(glass: glass));
/// ```
/// Pass it to [LiquidGlassBuilder] and to [GlassAppearanceSettings].
class GlassAppearanceController extends ValueNotifier<GlassAppearance> {
  GlassAppearanceController([super.value = const GlassAppearance()])
    : _keyPrefix = defaultKeyPrefix,
      _persist = false;

  GlassAppearanceController._(super.value, this._keyPrefix) : _persist = true;

  static const defaultKeyPrefix = 'liquid_glass_';

  final String _keyPrefix;
  final bool _persist;

  String get _lookKey => '${_keyPrefix}look';
  String get _blurKey => '${_keyPrefix}blur';
  String get _transparencyKey => '${_keyPrefix}transparency';

  /// Reads the saved choice before `runApp`, so the first frame already
  /// uses it (no flicker). Without a saved choice: Liquid Glass, or
  /// Standard on [GlassDevice.isLowEnd] devices. If the storage can't be
  /// read, the error is reported to [FlutterError] and defaults are used.
  static Future<GlassAppearanceController> load({
    String keyPrefix = defaultKeyPrefix,
  }) async {
    final fallback = GlassAppearance(
      look: GlassDevice.isLowEnd ? GlassLook.standard : GlassLook.glass,
    );
    final controller = GlassAppearanceController._(fallback, keyPrefix);
    try {
      final prefs = await SharedPreferences.getInstance();
      T pick<T extends Enum>(List<T> values, String key, T orElse) {
        final name = prefs.getString(key);
        return values.firstWhere((v) => v.name == name, orElse: () => orElse);
      }

      controller.value = GlassAppearance(
        look: pick(GlassLook.values, controller._lookKey, fallback.look),
        blur: pick(GlassBlur.values, controller._blurKey, GlassBlur.auto),
        transparency: clampTransparency(
          prefs.getInt(controller._transparencyKey) ??
              GlassAppearance.defaultTransparency,
        ),
      );
    } catch (error, stack) {
      _report(error, stack, 'reading the saved glass appearance');
    }
    return controller;
  }

  static int clampTransparency(int percent) => percent.clamp(
    GlassAppearance.minTransparency,
    GlassAppearance.maxTransparency,
  );

  Future<void> setLook(GlassLook look) => _save(value.copyWith(look: look));

  Future<void> setBlur(GlassBlur blur) => _save(value.copyWith(blur: blur));

  /// Applies a Transparency for the whole app (the Apply button after a
  /// preview) and saves it.
  Future<void> setTransparency(int percent) =>
      _save(value.copyWith(transparency: clampTransparency(percent)));

  Future<void> _save(GlassAppearance next) async {
    value = next;
    if (!_persist) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lookKey, next.look.name);
      await prefs.setString(_blurKey, next.blur.name);
      await prefs.setInt(_transparencyKey, next.transparency);
    } catch (error, stack) {
      // The choice still applies until the app closes.
      _report(error, stack, 'saving the glass appearance');
    }
  }

  static void _report(Object error, StackTrace stack, String context) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'thy_liquid_glass',
        context: ErrorDescription(context),
      ),
    );
  }
}
