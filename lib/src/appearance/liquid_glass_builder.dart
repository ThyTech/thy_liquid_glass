import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/glass_colors.dart';
import '../widgets/liquid_glass.dart';
import 'glass_appearance.dart';

/// Wraps the app: applies the glass material for the current
/// [GlassAppearance] before the theme is built, provides
/// [GlassAppearanceScope] and a shared [BackdropGroup] to every route.
///
/// ```dart
/// LiquidGlassBuilder(
///   appearance: glass, // a GlassAppearanceController
///   builder: (context, appearance) => MaterialApp(
///     theme: LiquidGlassTheme.light(appearance),
///     darkTheme: LiquidGlassTheme.dark(appearance),
///     home: const HomePage(),
///   ),
/// )
/// ```
class LiquidGlassBuilder extends StatelessWidget {
  const LiquidGlassBuilder({
    super.key,
    required this.appearance,
    required this.builder,
  });

  final ValueListenable<GlassAppearance> appearance;
  final Widget Function(BuildContext context, GlassAppearance appearance)
  builder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<GlassAppearance>(
      valueListenable: appearance,
      builder: (context, value, _) {
        applyGlassAppearance(value);
        return GlassAppearanceScope(
          appearance: value,
          child: BackdropGroup(child: builder(context, value)),
        );
      },
    );
  }
}

/// Sets the glass material (Liquid Glass = clear, Standard = solid) and the
/// fill opacity before the theme is built. When anything changes, the whole
/// screen is repainted once, so no surface keeps the old material (an equal
/// decoration is not repainted by Flutter on its own).
///
/// [LiquidGlassBuilder] calls this; call it yourself only without it.
void applyGlassAppearance(GlassAppearance appearance) {
  GlassColors.applyGlass(appearance.isGlass);
  final solid = !appearance.isGlass;
  if (GlassMaterial.solid == solid &&
      GlassMaterial.fill == appearance.glassFill &&
      GlassMaterial.blurScale == appearance.glassBlurScale &&
      GlassMaterial.barFill == appearance.stickyFill &&
      GlassMaterial.barBlurScale == appearance.stickyBlurScale &&
      GlassMaterial.modalFill == appearance.modalFill &&
      GlassMaterial.modalBlurScale == appearance.modalBlurScale) {
    return;
  }
  GlassMaterial.solid = solid;
  GlassMaterial.fill = appearance.glassFill;
  GlassMaterial.blurScale = appearance.glassBlurScale;
  GlassMaterial.barFill = appearance.stickyFill;
  GlassMaterial.barBlurScale = appearance.stickyBlurScale;
  GlassMaterial.modalFill = appearance.modalFill;
  GlassMaterial.modalBlurScale = appearance.modalBlurScale;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    void visit(RenderObject o) {
      o.markNeedsPaint();
      o.visitChildren(visit);
    }

    for (final view in RendererBinding.instance.renderViews) {
      visit(view);
    }
  });
}
