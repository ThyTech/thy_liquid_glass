// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Color tokens used by every Liquid Glass widget, for light and dark.
///
/// The accent colors ([primary], [accent]) and status colors are set once
/// by the app with [configure] (usually from its brand), the neutrals follow
/// the theme brightness. [applyGlass] tints the light page background so
/// white glass cards stay visible; [LiquidGlassBuilder] calls it for you.
abstract final class GlassColors {
  static const Color defaultPrimary = Color(0xFF007AFF);
  static const Color defaultAccent = Color(0xFF64D2FF);
  static const Color defaultSuccess = Color(0xFF10B981);
  static const Color defaultInfo = Color(0xFF3B82F6);
  static const Color defaultError = Color(0xFFEF4444);

  static Color _primary = defaultPrimary;
  static Color _accent = defaultAccent;
  static Color _success = defaultSuccess;
  static Color _info = defaultInfo;
  static Color _error = defaultError;

  /// Main color: selected segment, progress, focused input (light theme).
  static Color get primary => _primary;

  /// Bright accent used in the dark theme where [primary] is too dark.
  static Color get accent => _accent;
  static Color get success => _success;
  static Color get info => _info;
  static Color get error => _error;

  /// Sets the app colors. Omitted values go back to their defaults.
  static void configure({
    Color? primary,
    Color? accent,
    Color? success,
    Color? info,
    Color? error,
  }) {
    _primary = primary ?? defaultPrimary;
    _accent = accent ?? defaultAccent;
    _success = success ?? defaultSuccess;
    _info = info ?? defaultInfo;
    _error = error ?? defaultError;
  }

  /// Primary color for the given brightness ([accent] in dark).
  static Color primaryFor({required bool dark}) => dark ? _accent : _primary;

  static const Color _lightBackgroundPlain = Color(0xFFFFFFFF);
  static const Color _lightBackgroundSecondaryPlain = Color(0xFFF8FAFC);
  static Color _bg = _lightBackgroundPlain;
  static Color _bg2 = _lightBackgroundSecondaryPlain;

  /// Light page background. Soft blue-grey in Liquid Glass so white glass
  /// cards stand out (see [applyGlass]), white in Standard.
  static Color get lightBackground => _bg;
  static Color get lightBackgroundSecondary => _bg2;

  /// Called when the look changes, after [configure].
  static void applyGlass(bool glass) {
    if (!glass) {
      _bg = _lightBackgroundPlain;
      _bg2 = _lightBackgroundSecondaryPlain;
      return;
    }
    _bg = Color.alphaBlend(
      _primary.withValues(alpha: 0.05),
      const Color(0xFFF2F4F7),
    );
    _bg2 = Color.alphaBlend(
      _primary.withValues(alpha: 0.07),
      const Color(0xFFEDF0F4),
    );
  }

  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF111827);
  // Gray 700: stays readable on clear glass over bright content.
  static const Color lightTextSecondary = Color(0xFF374151);

  static const Color darkBackground = Color(0xFF111827);
  static const Color darkBackgroundSecondary = Color(0xFF1F2937);
  static const Color darkCard = Color(0xFF374151);
  static const Color darkText = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFD1D5DB);

  /// Text colors for the given brightness.
  static Color textFor({required bool dark}) => dark ? darkText : lightText;
  static Color textSecondaryFor({required bool dark}) =>
      dark ? darkTextSecondary : lightTextSecondary;

  /// Shared hairline (dividers, thin borders): ink color at 12%.
  static Color hairlineFor({required bool dark}) => dark
      ? Colors.white.withValues(alpha: 0.12)
      : const Color(0xFF0F172A).withValues(alpha: 0.12);
}
