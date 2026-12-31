// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/glass_colors.dart';
import '../appearance/glass_appearance.dart';
import 'liquid_glass.dart';

/// Latar gradasi lembut untuk tampilan Liquid Glass tema terang. Kaca baru
/// terlihat bila ada warna di belakangnya; di latar putih polos kartu kaca
/// tampak seperti kartu biasa. Digambar sekali (RepaintBoundary).
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, this.child});

  final Widget? child;

  /// Gradasi dasar (dipakai juga oleh sheet Beranda).
  static LinearGradient baseGradient({bool dark = false}) => dark
      ? LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              GlassColors.accent.withValues(alpha: 0.16),
              const Color(0xFF0B1220),
            ),
            const Color(0xFF0F172A),
            Color.alphaBlend(
              GlassColors.info.withValues(alpha: 0.12),
              const Color(0xFF0B1220),
            ),
          ],
        )
      : LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              GlassColors.primary.withValues(alpha: 0.14),
              const Color(0xFFF3F5F9),
            ),
            const Color(0xFFF6F8FB),
            Color.alphaBlend(
              GlassColors.info.withValues(alpha: 0.14),
              const Color(0xFFF3F5F9),
            ),
          ],
        );

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              isComplex: true,
              willChange: false,
              painter: _BackdropPainter(
                GlassColors.primary,
                dark: Theme.of(context).brightness == Brightness.dark,
              ),
            ),
          ),
        ),
        ?child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.primary, {required this.dark});

  final Color primary;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = GlassBackdrop.baseGradient(dark: dark).createShader(rect),
    );
    void blob(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final w = size.width, h = size.height;
    if (dark) {
      // Tema gelap: cahaya warna lebih terang agar kaca bening terlihat.
      blob(
        Offset(w * 0.95, h * 0.06),
        w * 0.85,
        GlassColors.accent.withValues(alpha: 0.30),
      );
      blob(
        Offset(w * 0.02, h * 0.42),
        w * 0.75,
        GlassColors.info.withValues(alpha: 0.20),
      );
      blob(
        Offset(w * 0.90, h * 0.86),
        w * 0.70,
        const Color(0xFF8B5CF6).withValues(alpha: 0.18),
      );
      return;
    }
    // Cahaya warna cukup kuat agar kaca bening (tembus pandang) terlihat.
    blob(Offset(w * 0.95, h * 0.06), w * 0.85, primary.withValues(alpha: 0.30));
    blob(
      Offset(w * 0.02, h * 0.42),
      w * 0.75,
      GlassColors.info.withValues(alpha: 0.26),
    );
    blob(
      Offset(w * 0.90, h * 0.86),
      w * 0.70,
      GlassColors.success.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.primary != primary || old.dark != dark;
}

/// Transisi halaman bawaan platform, dengan [GlassBackdrop] di belakang tiap
/// halaman (tampilan kaca tema terang). Transisinya sendiri tidak berubah.
class GlassPageTransitionsBuilder extends PageTransitionsBuilder {
  const GlassPageTransitionsBuilder();

  static const _defaults = PageTransitionsTheme();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final platform = Theme.of(context).platform;
    final inner =
        _defaults.builders[platform] ?? const ZoomPageTransitionsBuilder();
    return inner.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      GlassBackdrop(child: child),
    );
  }
}

extension GlassPageBackground on BuildContext {
  /// Latar Scaffold/AppBar: transparan di tampilan kaca tema terang (agar
  /// [GlassBackdrop] terlihat), warna aslinya di luar itu. Latar gelap
  /// (mis. layar kamera) tidak diubah.
  Color? glassPageBackground(Color? color) {
    if (!GlassAppearanceScope.of(this).isGlass) return color;
    final dark = Theme.of(this).brightness == Brightness.dark;
    // Latar halaman bawaan (termasuk abu kebiruan tampilan kaca) selalu
    // diganti transparan agar gradasi warna di belakang kaca terlihat.
    final pageBackgrounds = {
      GlassColors.lightBackground.toARGB32(),
      GlassColors.lightBackgroundSecondary.toARGB32(),
      GlassColors.darkBackground.toARGB32(),
      GlassColors.darkBackgroundSecondary.toARGB32(),
    };
    if (color == null ||
        pageBackgrounds.contains(color.toARGB32()) ||
        isNeutralSurface(color, dark: dark)) {
      return Colors.transparent;
    }
    return color;
  }
}
