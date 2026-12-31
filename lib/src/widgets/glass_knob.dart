import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../appearance/glass_appearance.dart';
import 'glass_lens_distortion.dart';
import 'liquid_glass.dart';

/// Floating glass pill used as the thumb of [GlassSlider], [GlassSwitch],
/// the floating segmented control and the floating nav bar lens (iOS 26
/// controls): clear glass with its own blur, a bright rim, a soft shadow and
/// lens distortion at the edges, so whatever is under it (the track, the bar)
/// shows through and bends at the rim.
///
/// It fills the size its parent gives it. While [lifted] it grows
/// [liftScale] times around its center (drawn outside its own box, the
/// layout does not move) and turns clearer, like a lens picked up by the
/// finger. The Standard look draws a solid knob and never lifts.
class GlassKnob extends StatelessWidget {
  const GlassKnob({
    super.key,
    this.lifted = false,
    this.liftScale = 1.3,
    this.depth = 10,
    this.duration = const Duration(milliseconds: 200),
    this.overContent = false,
    this.soft = false,
    this.child,
  });

  /// [liftScale] of a knob that rests inside its track (the floating nav
  /// lens and the floating segmented thumb): it starts smaller than the
  /// track, so it grows more to reach past it as a bubble.
  static const double insetLiftScale = 1.45;

  /// How long a knob stays lifted after a tap, while it moves to its new
  /// place, before it settles back to its normal size.
  static const Duration settleDelay = Duration(milliseconds: 260);

  /// Pressed or dragged: bigger and clearer.
  final bool lifted;

  /// Size factor while [lifted] (1 = no growth).
  final double liftScale;

  /// Width of the band at the rim that bends what is behind (dp).
  final double depth;

  /// Duration of the lift animation.
  final Duration duration;

  /// A pure lens drawn on top of the content it marks (the selected icon
  /// and label of the floating nav bar and segmented control), like the
  /// iOS 26 lens: no fill, blur or shadow, it magnifies what is under it
  /// and bends it at the rim, so the selected label shows distorted through
  /// the lens. Pair it with a normal knob of the same size under the
  /// content, which gives the label a readable base. Only takes effect
  /// where the lens shader runs ([GlassLensDistortion.availableFor]);
  /// callers leave it out otherwise.
  final bool overContent;

  /// A highlight like the selected item of the macOS Dock (the floating nav
  /// lens and segmented thumb, which rest inside their track): the normal
  /// glass edge and shadow with half of the glossy white
  /// top, so it shows a little volume like the glass buttons. With
  /// [overContent] the lens draws no edge of its own, so the rim of the
  /// knob under it is not doubled.
  final bool soft;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final appearance = GlassAppearanceScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final blur = appearance.blurOn;
    final solid = GlassMaterial.solid;
    final over = overContent && GlassLensDistortion.availableFor(blur: blur);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        return OverflowBox(
          maxWidth: w * liftScale,
          maxHeight: h * liftScale,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: lifted && !solid ? 1.0 : 0.0),
            duration: duration,
            curve: Curves.easeOutCubic,
            child: child,
            builder: (context, t, child) {
              final s = 1 + (liftScale - 1) * t;
              // Glass at rest, clearer lifted; fixed control glass, not the
              // Transparency setting ([GlassMaterial.controlFillOf]).
              // Over content: a pure lens without fill; the knob under the
              // label gives it a readable base.
              final fill = over
                  ? 0.0
                  : ui.lerpDouble(
                      GlassMaterial.controlFillOf(dark: dark),
                      GlassMaterial.controlLiftedFill,
                      t,
                    )!;
              const r = 999.0;
              return SizedBox(
                width: w * s,
                height: h * s,
                child: GlassLensDistortion(
                  enabled: blur,
                  radius: r,
                  // Over content: a wider bending band reaches the label.
                  // Soft: the pill hugs the label, so a narrow band and a
                  // light magnification keep it readable.
                  depth: (over ? depth * (soft ? 0.5 : 1.6) : depth) * s,
                  reach: 0,
                  // Over content: magnifies the label under it.
                  magnify: over ? (soft ? 1.04 : 1.12) + 0.06 * t : 1,
                  child: LiquidGlass(
                    radius: r,
                    blur: blur,
                    // Own backdrop so the blur reads the lens result and the
                    // track painted just before it.
                    grouped: false,
                    // Light blur: the track under the knob stays visible.
                    // Over content: no blur, the label stays sharp.
                    sigma: over ? 0 : 4,
                    blurScale: GlassMaterial.controlBlurScale,
                    // Over content: colors as they are (no banding).
                    saturate: !over,
                    dark: dark,
                    // Over content: the knob under the label casts it.
                    shadow: !over,
                    // Soft: the lens over the knob adds no second rim.
                    edge: soft && over ? 0 : 1,
                    fill: fill,
                    // Glossy glass, not a flat grey pill: light caught at
                    // the top fading to clear glass at the bottom, where
                    // the track shows through. Softer while lifted (clear
                    // lens); none on the pure lens over content, half on a
                    // soft knob.
                    child: over
                        ? (child ?? const SizedBox.expand())
                        : DecoratedBox(
                            decoration: ShapeDecoration(
                              shape: const StadiumBorder(),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(
                                    alpha:
                                        (dark ? 0.16 : 0.6) *
                                        (soft ? 0.5 : 1) *
                                        (1 - t * 0.6),
                                  ),
                                  Colors.white.withValues(alpha: 0),
                                ],
                                stops: const [0, 0.6],
                              ),
                            ),
                            child: child ?? const SizedBox.expand(),
                          ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
