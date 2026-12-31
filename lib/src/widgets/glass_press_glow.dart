// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'liquid_glass.dart';

/// Efek tekan tombol kaca ala iOS 26 (Liquid Glass "interactive"): cahaya
/// lembut menyala dari titik jari, tetap selama ditekan, lalu memudar saat
/// dilepas. Menggantikan riak (ripple) Material; dipasang lewat
/// `ButtonStyle.splashFactory` di [glassButtonStyle].
class GlassPressGlow extends InteractiveInkFeature {
  GlassPressGlow({
    required MaterialInkController controller,
    required super.referenceBox,
    required Offset position,
    required TextDirection textDirection,
    bool containedInkWell = true,
    RectCallback? rectCallback,
    BorderRadius? borderRadius,
    super.customBorder,
    super.onRemoved,
  }) : _position = position,
       _textDirection = textDirection,
       _borderRadius = borderRadius ?? BorderRadius.zero,
       _clip =
           rectCallback ??
           (containedInkWell ? () => Offset.zero & referenceBox.size : null),
       super(controller: controller, color: Colors.white) {
    final size = referenceBox.size;
    _target = size.shortestSide * 0.5 + size.longestSide * 0.35;
    _grow =
        AnimationController(
            duration: const Duration(milliseconds: 260),
            vsync: controller.vsync,
          )
          ..addListener(controller.markNeedsPaint)
          ..forward();
    _fade =
        AnimationController(
            duration: const Duration(milliseconds: 160),
            vsync: controller.vsync,
          )
          ..addListener(controller.markNeedsPaint)
          ..addStatusListener((s) {
            if (s == AnimationStatus.dismissed && _released) dispose();
          })
          ..forward();
    controller.addInkFeature(this);
  }

  static const InteractiveInkFeatureFactory splashFactory = _Factory();

  final Offset _position;
  final TextDirection _textDirection;
  final BorderRadius _borderRadius;
  final RectCallback? _clip;
  late final double _target;
  late final AnimationController _grow;
  late final AnimationController _fade;
  bool _released = false;

  @override
  void confirm() => _release(const Duration(milliseconds: 420));

  @override
  void cancel() => _release(const Duration(milliseconds: 240));

  void _release(Duration d) {
    if (_released) return;
    _released = true;
    _fade.reverseDuration = d;
    _fade.reverse();
  }

  @override
  void dispose() {
    _grow.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  void paintFeature(Canvas canvas, Matrix4 transform) {
    final a = Curves.easeOut.transform(_fade.value);
    if (a <= 0) return;
    final r =
        _target * (0.55 + 0.45 * Curves.easeOutCubic.transform(_grow.value));
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.42 * a),
          Colors.white.withValues(alpha: 0.16 * a),
          Colors.white.withValues(alpha: 0),
        ],
        stops: const [0, 0.45, 1],
      ).createShader(Rect.fromCircle(center: _position, radius: r));
    paintInkCircle(
      canvas: canvas,
      transform: transform,
      paint: paint,
      center: _position,
      radius: r,
      textDirection: _textDirection,
      customBorder: customBorder,
      borderRadius: _borderRadius,
      clipCallback: _clip,
    );
  }
}

class _Factory extends InteractiveInkFeatureFactory {
  const _Factory();

  @override
  InteractiveInkFeature create({
    required MaterialInkController controller,
    required RenderBox referenceBox,
    required Offset position,
    required Color color,
    required TextDirection textDirection,
    bool containedInkWell = false,
    RectCallback? rectCallback,
    BorderRadius? borderRadius,
    ShapeBorder? customBorder,
    double? radius,
    VoidCallback? onRemoved,
  }) {
    // Tampilan Standar: tanpa efek kaca sama sekali, jadi status tekan
    // memakai riak Material biasa, bukan cahaya kaca.
    if (GlassMaterial.solid) {
      return InkRipple.splashFactory.create(
        controller: controller,
        referenceBox: referenceBox,
        position: position,
        color: color,
        textDirection: textDirection,
        containedInkWell: containedInkWell,
        rectCallback: rectCallback,
        borderRadius: borderRadius,
        customBorder: customBorder,
        radius: radius,
        onRemoved: onRemoved,
      );
    }
    return GlassPressGlow(
      controller: controller,
      referenceBox: referenceBox,
      position: position,
      textDirection: textDirection,
      containedInkWell: containedInkWell,
      rectCallback: rectCallback,
      borderRadius: borderRadius,
      customBorder: customBorder,
      onRemoved: onRemoved,
    );
  }
}
