// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'liquid_glass.dart';

/// Progress bar ala iOS (UIProgressView / ProgressView): track kapsul abu
/// sistem, isi kapsul warna aksen yang terisi dari awal (leading) ke akhir
/// (trailing) dan bergerak halus saat nilainya berubah. Di tampilan kaca isi
/// diberi kilau tipis di bagian atas; Standar = warna polos.
///
/// [value] null = tidak tentu (indeterminate): kapsul pendek bergeser
/// bolak-balik, dipakai bila lamanya proses tidak diketahui.
class GlassProgressBar extends StatelessWidget {
  const GlassProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.trackColor,
    this.height = 6,
    this.duration = const Duration(milliseconds: 420),
    this.semanticsLabel,
  });

  final double? value;
  final Color color;

  /// Warna track; null = abu sistem iOS (menyesuaikan terang/gelap).
  final Color? trackColor;
  final double height;

  /// Lama animasi pergeseran isi saat [value] berubah.
  final Duration duration;
  final String? semanticsLabel;

  static Color systemTrack({required bool dark}) =>
      const Color(0xFF787880).withValues(alpha: dark ? 0.36 : 0.20);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final glass = !GlassDecor.isSolid(context);
    final track = trackColor ?? systemTrack(dark: dark);
    final v = value;

    Widget bar(double t) => CustomPaint(
      size: Size.fromHeight(height),
      painter: _BarPainter(
        from: 0,
        to: t,
        color: color,
        track: track,
        glass: glass,
        rtl: Directionality.of(context) == TextDirection.rtl,
      ),
    );

    final Widget child = v == null
        ? _Indeterminate(
            height: height,
            color: color,
            track: track,
            glass: glass,
          )
        : TweenAnimationBuilder<double>(
            tween: Tween(end: v.clamp(0.0, 1.0)),
            duration: duration,
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => bar(t),
          );

    return Semantics(
      label: semanticsLabel,
      value: v == null ? null : '${(v.clamp(0.0, 1.0) * 100).round()}%',
      child: SizedBox(height: height, width: double.infinity, child: child),
    );
  }
}

class _Indeterminate extends StatefulWidget {
  const _Indeterminate({
    required this.height,
    required this.color,
    required this.track,
    required this.glass,
  });

  final double height;
  final Color color;
  final Color track;
  final bool glass;

  @override
  State<_Indeterminate> createState() => _IndeterminateState();
}

class _IndeterminateState extends State<_Indeterminate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        const len = 0.36;
        final start = Curves.easeInOut.transform(_c.value) * (1 - len);
        return CustomPaint(
          size: Size.fromHeight(widget.height),
          painter: _BarPainter(
            from: start,
            to: start + len,
            color: widget.color,
            track: widget.track,
            glass: widget.glass,
            rtl: rtl,
          ),
        );
      },
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.from,
    required this.to,
    required this.color,
    required this.track,
    required this.glass,
    required this.rtl,
  });

  final double from;
  final double to;
  final Color color;
  final Color track;
  final bool glass;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final r = Radius.circular(h / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      Paint()..color = track,
    );
    if (to <= from || to <= 0) return;

    // Isi minimal setinggi bar agar ujungnya tetap bulat (kapsul).
    var a = from * size.width;
    var b = to * size.width;
    if (b - a < h) {
      if (from == 0) {
        b = h;
      } else {
        a = b - h;
      }
    }
    if (rtl) {
      final w = size.width;
      (a, b) = (w - b, w - a);
    }
    final rect = Rect.fromLTRB(a, 0, b, h);
    final fill = Paint();
    if (glass) {
      fill.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(color, Colors.white, 0.35)!, color, color],
        stops: const [0, 0.55, 1],
      ).createShader(rect);
    } else {
      fill.color = color;
    }
    canvas.drawRRect(RRect.fromRectAndRadius(rect, r), fill);
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.from != from ||
      old.to != to ||
      old.color != color ||
      old.track != track ||
      old.glass != glass ||
      old.rtl != rtl;
}
