import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'liquid_glass.dart';

/// Input border of the glass look: a pill of glass like the macOS
/// Spotlight field, with the glass edge ([paintGlassEdge]) instead of a
/// drawn outline. Fields taller than one line get rounded corners of at
/// most [maxRadius].
///
/// [focused] brightens the edge a little. A visible [borderSide] (e.g. the
/// error color) is drawn on top of the edge; the error text under the field
/// says what is wrong, so the color is never the only signal.
class GlassInputBorder extends OutlineInputBorder {
  const GlassInputBorder({
    required this.dark,
    this.focused = false,
    this.maxRadius = 28,
    super.borderSide = BorderSide.none,
  });

  final bool dark;
  final bool focused;
  final double maxRadius;

  BorderRadius _radiusFor(Rect rect) =>
      BorderRadius.circular(math.min(rect.height / 2, maxRadius));

  @override
  GlassInputBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => GlassInputBorder(
    dark: dark,
    focused: focused,
    maxRadius: maxRadius,
    borderSide: borderSide ?? this.borderSide,
  );

  @override
  GlassInputBorder scale(double t) => GlassInputBorder(
    dark: dark,
    focused: focused,
    maxRadius: maxRadius * t,
    borderSide: borderSide.scale(t),
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is GlassInputBorder ? (t < 0.5 ? a : this) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is GlassInputBorder ? (t < 0.5 ? this : b) : super.lerpTo(b, t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path()
    ..addRRect(_radiusFor(rect).toRRect(rect).deflate(borderSide.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_radiusFor(rect).toRRect(rect));

  @override
  void paintInterior(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    TextDirection? textDirection,
  }) {
    canvas.drawRRect(_radiusFor(rect).toRRect(rect), paint);
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    final rr = _radiusFor(rect).toRRect(rect);
    paintGlassEdge(canvas, rr, rect, dark: dark, strength: focused ? 1.6 : 1);
    if (borderSide.style != BorderStyle.none && borderSide.width > 0) {
      canvas.drawRRect(rr.deflate(borderSide.width / 2), borderSide.toPaint());
    }
  }

  @override
  bool operator ==(Object other) =>
      other is GlassInputBorder &&
      other.dark == dark &&
      other.focused == focused &&
      other.maxRadius == maxRadius &&
      other.borderSide == borderSide;

  @override
  int get hashCode => Object.hash(dark, focused, maxRadius, borderSide);
}
