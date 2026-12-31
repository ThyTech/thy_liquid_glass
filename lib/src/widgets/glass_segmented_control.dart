import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../appearance/glass_appearance.dart';
import '../theme/glass_colors.dart';
import 'glass_knob.dart';
import 'glass_lens_distortion.dart';
import 'glass_progress_bar.dart';
import 'liquid_glass.dart';

/// Satu pilihan di [GlassSegmentedControl].
class GlassSegment<T> {
  const GlassSegment({
    required this.value,
    required this.label,
    this.icon,
    this.badge,
    this.enabled = true,
  });

  final T value;
  final String label;

  /// Ikon di atas label (kontrol jadi dua baris).
  final IconData? icon;

  /// Angka kecil di samping label (mis. jumlah data); tidak tampil bila
  /// null atau 0.
  final int? badge;
  final bool enabled;
}

/// Kontrol segmen bergaya Liquid Glass iOS: wadah kapsul kaca bening dengan
/// lensa pilihan yang meluncur (melar saat bergerak, sedikit memantul),
/// bisa diketuk atau digeser dengan jari, dan memantul kenyal saat digeser
/// ke pilihan lain (sama seperti nav bar). Dipakai untuk semua tab di dalam
/// halaman. Tampilan Standar: bentuk sama, bahan padat.
///
/// [floatingThumb]: iOS 26 controls style. The track is a grey inset pill
/// and the selected segment is a clear glass pill ([GlassKnob]) that rests
/// inside the track like the floating nav lens and only lifts into a bubble
/// past the track while pressed or dragged; the selected label uses the
/// normal text color.
class GlassSegmentedControl<T> extends StatefulWidget {
  const GlassSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.height = 44,
    this.fontSize = 13,
    this.tint,
    this.inactiveColor,
    this.floatingThumb = false,
  });

  final List<GlassSegment<T>> segments;
  final T selected;

  /// Null = seluruh kontrol nonaktif.
  final ValueChanged<T>? onChanged;
  final double height;
  final double fontSize;

  /// Rona lensa pilihan (bawaan: warna utama).
  final Color? tint;

  /// Warna teks pilihan yang tidak aktif.
  final Color? inactiveColor;

  /// Selected segment as a floating glass pill over a grey inset track
  /// (see the class docs). False = the tinted lens inside the track.
  final bool floatingThumb;

  @override
  State<GlassSegmentedControl<T>> createState() =>
      _GlassSegmentedControlState<T>();
}

class _GlassSegmentedControlState<T> extends State<GlassSegmentedControl<T>>
    with TickerProviderStateMixin {
  static const double _pad = 4;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  )..value = 1;
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..value = 1;
  late double _from = _index.toDouble();
  late double _to = _index.toDouble();
  double? _drag;
  bool _pressed = false;

  /// After a tap the lens stays lifted while it moves to the new segment, like
  /// the slider thumb while dragged, then settles.
  Timer? _settle;

  void _lift() {
    _settle?.cancel();
    setState(() => _pressed = true);
  }

  void _drop({bool later = false}) {
    _settle?.cancel();
    if (!later) {
      setState(() => _pressed = false);
      return;
    }
    _settle = Timer(const Duration(milliseconds: 260), () {
      if (mounted) setState(() => _pressed = false);
    });
  }

  int get _index => math.max(
    0,
    widget.segments.indexWhere((s) => s.value == widget.selected),
  );

  bool get _enabled => widget.onChanged != null;

  double get _pos =>
      _drag ?? ui.lerpDouble(_from, _to, _curve.transform(_c.value))!;

  /// Standar: geser biasa tanpa memantul (tanpa animasi kaca cair).
  Curve get _curve =>
      GlassMaterial.solid ? Curves.easeOutCubic : Curves.easeOutBack;

  double get _stretch => GlassMaterial.solid
      ? 0
      : _drag != null
      ? 0.08
      : math.sin(math.pi * _c.value) *
            math.min(1.0, (_to - _from).abs()) *
            0.25;

  /// Goyangan jeli meluruh setelah digeser ke pilihan lain.
  double get _wobble {
    final t = _bounce.value;
    if (GlassMaterial.solid || t >= 1) return 0;
    return math.sin(t * math.pi * 3) * math.pow(1 - t, 2) * 0.16;
  }

  @override
  void initState() {
    super.initState();
    GlassLensShader.load();
    GlassLensShader.program.addListener(_onShader);
  }

  /// The floating thumb moves above the labels once the lens shader is
  /// ready ([GlassKnob.overContent]).
  void _onShader() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(GlassSegmentedControl<T> old) {
    super.didUpdateWidget(old);
    if (_drag == null && _index != _to.round()) {
      _animateTo(_index.toDouble());
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    _c.dispose();
    _bounce.dispose();
    GlassLensShader.program.removeListener(_onShader);
    super.dispose();
  }

  void _animateTo(double target) {
    _from = _pos;
    _drag = null;
    _to = target;
    _c.forward(from: 0);
  }

  /// Pilih [i]; pilihan nonaktif → lensa kembali ke pilihan sekarang.
  void _commit(int i, {bool bounce = false}) {
    final seg = widget.segments[i];
    if (!seg.enabled) {
      _animateTo(_index.toDouble());
      return;
    }
    _animateTo(i.toDouble());
    if (i != _index) {
      if (bounce) _bounce.forward(from: 0);
      HapticFeedback.selectionClick();
      widget.onChanged?.call(seg.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = widget.tint ?? GlassColors.primary;
    final floating = widget.floatingThumb;
    // Thumb above the labels (selected label seen through the lens).
    final over =
        floating &&
        GlassLensDistortion.availableFor(
          blur: GlassAppearanceScope.of(context).blurOn,
        );
    final active = floating
        ? GlassColors.textFor(dark: dark)
        : GlassDecor.segmentActiveText(context, standard: Colors.white);
    final inactive =
        widget.inactiveColor ??
        (dark ? GlassColors.darkTextSecondary : GlassColors.lightTextSecondary);
    final n = widget.segments.length;
    final h = widget.height;

    return Opacity(
      opacity: _enabled ? 1 : 0.5,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final slot = (w - _pad * 2) / n;
          double posAt(double dx) =>
              ((dx - _pad) / slot - 0.5).clamp(0.0, n - 1.0);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _enabled ? (_) => _lift() : null,
            onTapCancel: _enabled ? _drop : null,
            onTapUp: _enabled
                ? (d) {
                    _drop(later: true);
                    _commit(posAt(d.localPosition.dx).round());
                  }
                : null,
            onHorizontalDragStart: _enabled
                ? (d) {
                    _c.stop();
                    _settle?.cancel();
                    setState(() {
                      _pressed = true;
                      _drag = posAt(d.localPosition.dx);
                    });
                  }
                : null,
            onHorizontalDragUpdate: _enabled
                ? (d) => setState(() => _drag = posAt(d.localPosition.dx))
                : null,
            onHorizontalDragEnd: _enabled
                ? (_) {
                    final i = (_drag ?? _to).round();
                    _drop();
                    _commit(i, bounce: true);
                  }
                : null,
            child: Container(
              width: w,
              height: h,
              decoration: floating
                  ? ShapeDecoration(
                      shape: const StadiumBorder(),
                      color: GlassProgressBar.systemTrack(dark: dark),
                    )
                  : GlassDecor.segmentTrack(
                      context,
                      color: tint,
                      borderRadius: BorderRadius.circular(h / 2),
                    ),
              child: AnimatedBuilder(
                animation: Listenable.merge([_c, _bounce]),
                builder: (context, _) {
                  final pos = _pos;
                  final st = _stretch;
                  final wob = _wobble;
                  final thumbW = slot * (1 + st) * (1 + wob);
                  // At rest the thumb sits inside the track (floating too);
                  // only the lifted knob grows past it.
                  final restH = h - _pad * 2;
                  final thumbH = restH * (1 - st * 0.18) * (1 - wob * 0.5);
                  final cx = _pad + slot * (pos + 0.5);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: cx - thumbW / 2,
                        top: (h - thumbH) / 2,
                        width: thumbW,
                        height: thumbH,
                        child: floating
                            ? GlassKnob(
                                lifted: _pressed,
                                liftScale: GlassKnob.insetLiftScale,
                                soft: true,
                              )
                            : AnimatedScale(
                                scale: _pressed && !GlassMaterial.solid
                                    ? 1.06
                                    : 1,
                                duration: const Duration(milliseconds: 160),
                                curve: Curves.easeOut,
                                child: DecoratedBox(
                                  decoration: GlassDecor.segmentThumb(
                                    context,
                                    active: true,
                                    color: tint,
                                    borderRadius: BorderRadius.circular(
                                      thumbH / 2,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: _pad),
                        child: Row(
                          children: [
                            for (var i = 0; i < n; i++)
                              Expanded(
                                child: _SegmentLabel(
                                  segment: widget.segments[i],
                                  t: (1 - (pos - i).abs()).clamp(0.0, 1.0),
                                  selected: i == _index,
                                  active: active,
                                  inactive: inactive,
                                  badgeColor: tint,
                                  fontSize: widget.fontSize,
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Thumb above the labels: the selected label shows
                      // magnified and bent through it.
                      if (over)
                        Positioned(
                          left: cx - thumbW / 2,
                          top: (h - thumbH) / 2,
                          width: thumbW,
                          height: thumbH,
                          child: GlassKnob(
                            lifted: _pressed,
                            liftScale: GlassKnob.insetLiftScale,
                            overContent: true,
                            soft: true,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel({
    required this.segment,
    required this.t,
    required this.selected,
    required this.active,
    required this.inactive,
    required this.badgeColor,
    required this.fontSize,
  });

  final GlassSegment segment;

  /// 0 = jauh dari lensa, 1 = tepat di bawah lensa.
  final double t;
  final bool selected;
  final Color active, inactive, badgeColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final color = Color.lerp(inactive, active, t)!;
    final on = t > 0.5;
    final halo = glassLabelHalo(
      dark: Theme.of(context).brightness == Brightness.dark,
    );
    final text = Text(
      segment.label,
      maxLines: 1,
      style: TextStyle(
        fontSize: fontSize,
        color: color,
        fontWeight: on ? FontWeight.w700 : FontWeight.w500,
        shadows: halo,
      ),
    );
    final badge = segment.badge;
    Widget label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        text,
        if (badge != null && badge > 0) ...[
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$badge',
              style: TextStyle(
                fontSize: fontSize - 2,
                fontWeight: FontWeight.bold,
                color: Color.lerp(badgeColor, active, t),
              ),
            ),
          ),
        ],
      ],
    );
    if (segment.icon != null) {
      label = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(segment.icon, color: color, size: fontSize + 6, shadows: halo),
          const SizedBox(height: 3),
          label,
        ],
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      enabled: segment.enabled,
      child: Opacity(
        opacity: segment.enabled ? 1 : 0.4,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(fit: BoxFit.scaleDown, child: label),
          ),
        ),
      ),
    );
  }
}
