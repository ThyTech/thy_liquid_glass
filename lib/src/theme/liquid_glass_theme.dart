// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../appearance/glass_appearance.dart';
import '../widgets/glass_backdrop.dart';
import '../widgets/glass_input_border.dart';
import '../widgets/glass_modal.dart';
import '../widgets/liquid_glass.dart';
import 'glass_colors.dart';

/// ThemeData for Liquid Glass, light and dark with one style: only contrast
/// changes between them.
///
/// Use [light]/[dark] for a ready theme seeded from [GlassColors.primary],
/// or [apply] on your own ThemeData. Build the theme inside
/// [LiquidGlassBuilder] so the glass material is set first.
abstract final class LiquidGlassTheme {
  static ThemeData light(GlassAppearance appearance, {ColorScheme? scheme}) =>
      apply(_base(dark: false, scheme: scheme), appearance: appearance);

  static ThemeData dark(GlassAppearance appearance, {ColorScheme? scheme}) =>
      apply(_base(dark: true, scheme: scheme), appearance: appearance);

  static ThemeData _base({required bool dark, ColorScheme? scheme}) {
    final brightness = dark ? Brightness.dark : Brightness.light;
    final surface = dark
        ? GlassColors.darkBackgroundSecondary
        : GlassColors.lightCard;
    final background = dark
        ? GlassColors.darkBackground
        : GlassColors.lightBackground;
    final colorScheme =
        (scheme ??
                ColorScheme.fromSeed(
                  seedColor: GlassColors.primary,
                  brightness: brightness,
                ))
            .copyWith(surface: surface, error: GlassColors.error);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      canvasColor: surface,
      cardColor: surface,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: GlassColors.textFor(dark: dark),
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: brightness,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarContrastEnforced: true,
          systemNavigationBarIconBrightness: dark
              ? Brightness.light
              : Brightness.dark,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        textStyle: TextStyle(color: GlassColors.textFor(dark: dark)),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: GlassColors.primaryFor(dark: dark),
          foregroundColor: dark ? GlassColors.darkBackground : Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
      // Brand color, not the seeded tonal primary (muted in light, pastel in
      // dark), so the main button stays prominent tinted glass in both.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: GlassColors.primaryFor(dark: dark),
          foregroundColor: dark ? GlassColors.darkBackground : Colors.white,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: GlassColors.hairlineFor(dark: dark),
        thickness: 1,
        space: 1,
      ),
    );
  }

  /// Makes [t] glassy: cards, sheets, dialogs, menus, buttons, inputs and
  /// segmented buttons become glass (no shadow, thin bright rim, rounder
  /// corners). In the Standard look the same shapes use a solid material.
  static ThemeData apply(ThemeData t, {required GlassAppearance appearance}) {
    final solid = !appearance.isGlass;
    final isDark = t.brightness == Brightness.dark;
    // Standard (solid): translucent colors are flattened, the bright rim
    // becomes a normal thin border, the page background is plain.
    Color flat(Color c) => solid
        ? (c.a == 0 || c.a >= 1
              ? c
              : Color.alphaBlend(c, GlassMaterial.base(dark: isDark)))
        : c;
    final solidEdge = BorderSide(color: GlassMaterial.edge(dark: isDark));
    final rim = solid
        ? solidEdge
        : BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.9),
          );
    final edge = BorderSide(color: GlassColors.hairlineFor(dark: isDark));
    final surface = isDark
        ? GlassColors.darkBackgroundSecondary
        : GlassColors.lightBackground;
    final primary = GlassColors.primaryFor(dark: isDark);
    // Glass: a soft gradient behind every page (GlassBackdrop through the
    // page transition); Scaffold & AppBar are transparent to show it.
    const glassPages = PageTransitionsTheme(
      builders: {
        TargetPlatform.android: GlassPageTransitionsBuilder(),
        TargetPlatform.iOS: GlassPageTransitionsBuilder(),
      },
    );
    OutlineInputBorder inputBorder(BorderSide side) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: side,
    );
    BorderSide inputRim(double darkAlpha, double lightAlpha) => solid
        ? solidEdge
        : BorderSide(
            color: Colors.white.withValues(
              alpha: isDark ? darkAlpha : lightAlpha,
            ),
          );
    return t.copyWith(
      scaffoldBackgroundColor: solid
          ? t.scaffoldBackgroundColor
          : Colors.transparent,
      pageTransitionsTheme: solid ? t.pageTransitionsTheme : glassPages,
      appBarTheme: t.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: t.cardTheme.copyWith(
        elevation: 0,
        shadowColor: Colors.transparent,
        color: solid
            ? GlassMaterial.base(dark: isDark)
            : Colors.white.withValues(alpha: kGlassFill),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: solid
              ? solidEdge
              : BorderSide(
                  color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.9),
                ),
        ),
      ),
      bottomSheetTheme: t.bottomSheetTheme.copyWith(
        elevation: 0,
        modalElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: flat(surface.withValues(alpha: 0.97)),
        modalBackgroundColor: flat(surface.withValues(alpha: 0.97)),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          side: rim,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: glassButtonStyle(
          t.elevatedButtonTheme.style ?? const ButtonStyle(),
          dark: isDark,
          fallback: t.colorScheme.primary,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: glassButtonStyle(
          t.filledButtonTheme.style ?? const ButtonStyle(),
          dark: isDark,
          fallback: t.colorScheme.primary,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: glassButtonStyle(
          t.outlinedButtonTheme.style ?? const ButtonStyle(),
          dark: isDark,
          outlined: true,
        ),
      ),
      // Glass only: text buttons become clear glass pills and icon buttons
      // clear glass circles, like iOS 26 alert and toolbar buttons. The
      // Standard look keeps them plain.
      textButtonTheme: solid
          ? t.textButtonTheme
          : TextButtonThemeData(
              style: glassButtonStyle(
                t.textButtonTheme.style ?? const ButtonStyle(),
                dark: isDark,
                outlined: true,
              ),
            ),
      iconButtonTheme: solid
          ? t.iconButtonTheme
          : IconButtonThemeData(
              style: glassButtonStyle(
                t.iconButtonTheme.style ?? const ButtonStyle(),
                dark: isDark,
                outlined: true,
              ),
            ),
      inputDecorationTheme: t.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: glassInputFillColor(dark: isDark),
        // Glass: a pill of glass with the glass edge, like the macOS
        // Spotlight field; Standard keeps outlined fields.
        border: solid
            ? inputBorder(inputRim(0.12, 0.65))
            : GlassInputBorder(dark: isDark),
        enabledBorder: solid
            ? inputBorder(inputRim(0.12, 0.65))
            : GlassInputBorder(dark: isDark),
        disabledBorder: solid
            ? inputBorder(inputRim(0.06, 0.40))
            : GlassInputBorder(dark: isDark),
        focusedBorder: solid
            ? inputBorder(BorderSide(color: primary, width: 1.5))
            : GlassInputBorder(dark: isDark, focused: true),
        errorBorder: solid
            ? inputBorder(BorderSide(color: GlassColors.error))
            : GlassInputBorder(
                dark: isDark,
                borderSide: BorderSide(color: GlassColors.error),
              ),
        focusedErrorBorder: solid
            ? inputBorder(BorderSide(color: GlassColors.error, width: 1.5))
            : GlassInputBorder(
                dark: isDark,
                focused: true,
                borderSide: BorderSide(color: GlassColors.error, width: 1.5),
              ),
      ),
      // Translucent dialog; the page behind it is blurred (showAppDialog).
      dialogTheme: t.dialogTheme.copyWith(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        // Glass: the modal glass, like modal sheets (the Transparency up
        // to 96%), so the page shows through (`showAppDialog` blurs the
        // page right behind it). Without blur the dialog is solid so its
        // text stays readable.
        backgroundColor: solid || !appearance.blurOn
            ? GlassMaterial.base(dark: isDark)
            : (isDark ? GlassColors.darkBackground : Colors.white).withValues(
                alpha: appearance.modalFill,
              ),
        // Glass: the same edge as glass cards (light along the top, soft
        // shade along the bottom), not a full outline.
        shape: solid
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: rim,
              )
            : _GlassEdgeBorder(dark: isDark),
      ),
      popupMenuTheme: t.popupMenuTheme.copyWith(
        color: glassMenuColor(dark: isDark),
        elevation: 2,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: edge,
        ),
      ),
      listTileTheme: t.listTileTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      // Segmented buttons: clear grey track, the selected segment is a
      // clear lens tinted with the primary color, like the nav bar.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.selected)) {
              return solid
                  ? flat(Colors.white.withValues(alpha: isDark ? 0.26 : 0.95))
                  : glassLensFill(GlassColors.primary, dark: isDark);
            }
            return glassInputFillColor(dark: isDark);
          }),
          foregroundColor: WidgetStateProperty.resolveWith((s) {
            final base = s.contains(WidgetState.selected)
                ? (isDark ? Colors.white : GlassColors.primary)
                : GlassColors.textSecondaryFor(dark: isDark);
            return s.contains(WidgetState.disabled)
                ? base.withValues(alpha: 0.38)
                : base;
          }),
          overlayColor: WidgetStatePropertyAll(
            (isDark ? Colors.white : Colors.black).withValues(alpha: 0.05),
          ),
          side: WidgetStatePropertyAll(
            solid
                ? solidEdge
                : BorderSide(
                    color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.70),
                  ),
          ),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
        ),
      ),
    );
  }
}

/// Rounded shape that paints the glass edge ([paintGlassEdge]) instead of a
/// border line, for glass dialogs.
class _GlassEdgeBorder extends RoundedRectangleBorder {
  const _GlassEdgeBorder({required this.dark})
    : super(borderRadius: const BorderRadius.all(Radius.circular(28)));

  final bool dark;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final rr = borderRadius.resolve(textDirection).toRRect(rect);
    paintGlassEdge(canvas, rr, rect, dark: dark);
  }

  @override
  bool operator ==(Object other) =>
      other is _GlassEdgeBorder &&
      other.dark == dark &&
      other.borderRadius == borderRadius;

  @override
  int get hashCode => Object.hash(dark, borderRadius);
}
