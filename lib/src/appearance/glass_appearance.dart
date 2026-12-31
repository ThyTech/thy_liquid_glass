import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// App look (Settings > Appearance).
enum GlassLook { glass, standard }

/// Glass blur. Auto = on, except on devices the app flags as low-end
/// ([GlassDevice.isLowEnd]) so scrolling stays smooth.
enum GlassBlur { auto, on, off }

/// Device capability flag. Set [isLowEnd] before `runApp` from your own
/// performance check; the package never guesses it.
abstract final class GlassDevice {
  static bool isLowEnd = false;
}

@immutable
class GlassAppearance {
  const GlassAppearance({
    this.look = GlassLook.glass,
    this.blur = GlassBlur.auto,
    this.transparency = defaultTransparency,
  });

  /// Range and default of the glass Transparency setting (percent).
  static const int minTransparency = 90;
  static const int maxTransparency = 100;
  static const int defaultTransparency = 95;

  /// Used when there is no [GlassAppearanceScope] (e.g. in widget tests).
  static const standard = GlassAppearance(look: GlassLook.standard);

  final GlassLook look;
  final GlassBlur blur;

  /// Glass fill transparency in percent ([minTransparency]–
  /// [maxTransparency]); 100 = fully clear (no fill, no blur), only the
  /// glass edge stays visible.
  final int transparency;

  /// Fill opacity for [GlassMaterial.fill] (e.g. 95% → 0.05).
  double get glassFill => fillAt(transparency);

  /// Blur multiplier for [GlassMaterial.blurScale]: 90% = 1 (full blur),
  /// 95% = 0.6, 99% = 0.05, 100% = 0 (clear glass like iOS).
  double get glassBlurScale => blurScaleAt(transparency);

  /// Fill of glass over content that moves behind it (fixed tops, a
  /// sheet's fixed title, floating bars, modal sheets, dialogs), for
  /// [GlassMaterial.barFill]: [overlayFillFloor] plus the Transparency fill
  /// (100% → 0.20, 95% → 0.25, 90% → 0.30), so it follows the setting and
  /// the content behind keeps showing through.
  double get stickyFill => overlayFillAt(transparency);

  /// Fill of modal glass (modal sheets with their fixed title and scroll
  /// bar, dialogs), for [GlassMaterial.modalFill]: the overlay glass of the
  /// Transparency, at most that of [modalMaxTransparency].
  double get modalFill => overlayFillAt(modalTransparencyAt(transparency));

  /// Blur multiplier of modal glass, for [GlassMaterial.modalBlurScale]: see
  /// [modalFill].
  double get modalBlurScale =>
      overlayBlurScaleAt(modalTransparencyAt(transparency));

  /// Highest Transparency modal glass follows: above it (97–100%) sheets
  /// and dialogs stay at 96%, so forms and text on them stay readable over
  /// any page while fixed headers and bars stay clearer. Below it they
  /// follow the setting (90% = clearest text, as the Appearance sheet says).
  static const int modalMaxTransparency = 96;

  /// The Transparency modal glass uses at a setting of [t] percent.
  static int modalTransparencyAt(int t) => math.min(t, modalMaxTransparency);

  /// Fill of glass over moving content at a Transparency of [t] percent:
  /// [overlayFillFloor] plus [fillAt].
  static double overlayFillAt(int t) => overlayFillFloor + fillAt(t);

  /// Fill of glass over moving content at 100%, in the theme's color (white
  /// in light, dark in dark): the glass reads as the theme's glass instead
  /// of taking the color of what is behind it (a clear sheet over the
  /// light theme's blue page turned blue).
  static const double overlayFillFloor = 0.2;

  /// Blur multiplier of that glass, for [GlassMaterial.barBlurScale]: see
  /// [overlayBlurScaleAt].
  double get stickyBlurScale => overlayBlurScaleAt(transparency);

  /// Highest Transparency the blur of glass over moving content follows:
  /// above it (99–100%) that glass keeps the blur of 98%. Without any blur
  /// (100%) the text behind ran straight into titles and labels; the blur
  /// of 97% (0.3) hid the lens distortion at the edges.
  static const int overlayBlurMaxTransparency = 98;

  /// Lowest blur multiplier of glass over moving content: the blur of
  /// [overlayBlurMaxTransparency] (about 0.15, sigma about 4 on a sheet), a
  /// light blur that still shows the colors and shapes behind clearly, bent
  /// by the lens at the edges, without text behind running into titles.
  static final double overlayBlurFloor = blurScaleAt(
    overlayBlurMaxTransparency,
  );

  /// [blurScaleAt] for glass over moving content: thins with the
  /// Transparency like glass cards, down to [overlayBlurFloor].
  static double overlayBlurScaleAt(int t) =>
      math.max(blurScaleAt(t), overlayBlurFloor);

  /// Fill for a transparency of [t] percent.
  static double fillAt(int t) => (100 - t) / 100;

  /// Blur multiplier for a transparency of [t] percent. 90–95%: linear
  /// 1 → 0.6. 95–100%: curved 0.6 · y^1.5 so the steps shrink near 100%
  /// (99% is almost clear without jumping away from 100%).
  static double blurScaleAt(int t) {
    if (t >= maxTransparency) return 0;
    if (t <= defaultTransparency) {
      return 1 -
          0.4 * (t - minTransparency) / (defaultTransparency - minTransparency);
    }
    final y = (maxTransparency - t) / (maxTransparency - defaultTransparency);
    return 0.6 * math.pow(y, 1.5).toDouble();
  }

  bool get isGlass => look == GlassLook.glass;

  /// Real blur (BackdropFilter) only where content moves behind the glass,
  /// e.g. the navigation bar.
  bool get blurOn =>
      isGlass &&
      switch (blur) {
        GlassBlur.on => true,
        GlassBlur.off => false,
        GlassBlur.auto => !GlassDevice.isLowEnd,
      };

  GlassAppearance copyWith({
    GlassLook? look,
    GlassBlur? blur,
    int? transparency,
  }) => GlassAppearance(
    look: look ?? this.look,
    blur: blur ?? this.blur,
    transparency: transparency ?? this.transparency,
  );

  @override
  bool operator ==(Object other) =>
      other is GlassAppearance &&
      other.look == look &&
      other.blur == blur &&
      other.transparency == transparency;

  @override
  int get hashCode => Object.hash(look, blur, transparency);
}

/// Gives the current [GlassAppearance] to every widget below it.
/// [LiquidGlassBuilder] inserts it for you.
class GlassAppearanceScope extends InheritedWidget {
  const GlassAppearanceScope({
    super.key,
    required this.appearance,
    required super.child,
  });

  final GlassAppearance appearance;

  static GlassAppearance of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<GlassAppearanceScope>()
          ?.appearance ??
      GlassAppearance.standard;

  @override
  bool updateShouldNotify(GlassAppearanceScope oldWidget) =>
      oldWidget.appearance != appearance;
}
