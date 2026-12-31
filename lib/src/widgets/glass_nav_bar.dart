import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_knob.dart';
import 'glass_lens_distortion.dart';
import 'liquid_glass.dart';

class GlassNavItem {
  const GlassNavItem(this.icon, this.activeIcon, this.label);
  final IconData icon, activeIcon;
  final String label;
}

/// Bilah navigasi kaca: lensa pilihan meluncur dengan efek "cair" (melar
/// saat bergerak, sedikit memantul) dan bisa digeser dengan jari. Setelah
/// digeser ke menu lain, lensa memantul kenyal seperti jeli saat mendarat.
///
/// [floatingLens]: iOS 26 tab bar style. The selected item is a floating
/// clear glass pill ([GlassKnob], own blur + lens distortion). At rest it
/// sits inside the bar as a soft highlight with a thin glass edge, like the
/// selected item of the macOS Dock; pressed or dragged it lifts into a
/// bubble that sticks out of the bar. Leave a few dp around the bar for it
/// (e.g. 8).
class GlassNavBar extends StatefulWidget {
  const GlassNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    required this.blur,
    required this.dark,
    required this.active,
    required this.inactive,
    this.floatingLens = false,
    this.fill,
  });

  final List<GlassNavItem> items;
  final int index;
  final ValueChanged<int> onChanged;
  final bool blur, dark;
  final Color active, inactive;

  /// Selected item as a floating glass pill bigger than the bar (see the
  /// class docs). False = the lens inside the bar.
  final bool floatingLens;

  /// Fill opacity of the bar glass; null = [GlassMaterial.themedFillOf]
  /// (white/dark glass that follows the Transparency). A low value such as
  /// [kGlassFill] gives a fully clear bar where the page shows through,
  /// only blurred (text over it still reads: without blur the glass is
  /// near-opaque).
  final double? fill;

  @override
  State<GlassNavBar> createState() => _GlassNavBarState();
}

class _GlassNavBarState extends State<GlassNavBar>
    with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..value = 1;
  // Pantulan jeli saat swipe mendarat di menu lain.
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..value = 1;
  late double _from = widget.index.toDouble();
  late double _to = widget.index.toDouble();
  double? _drag;
  bool _pressed = false;

  /// After a tap the lens stays lifted while it moves to the new tab, like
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

  double get _pos =>
      _drag ?? ui.lerpDouble(_from, _to, _curve.transform(_c.value))!;

  /// Standar: geser biasa tanpa memantul (tanpa animasi kaca cair).
  Curve get _curve =>
      GlassMaterial.solid ? Curves.easeOutCubic : Curves.easeOutBack;

  /// Goyangan meluruh: + = melebar & memipih, − = menyempit & meninggi.
  double get _wobble {
    final t = _bounce.value;
    if (GlassMaterial.solid || t >= 1) return 0;
    return math.sin(t * math.pi * 3) * math.pow(1 - t, 2) * 0.2;
  }

  double get _stretch => GlassMaterial.solid
      ? 0
      : _drag != null
      ? 0.12
      : math.sin(math.pi * _c.value) *
            math.min(1.0, (_to - _from).abs()) *
            0.35;

  @override
  void initState() {
    super.initState();
    GlassLensShader.load();
    GlassLensShader.program.addListener(_onShader);
  }

  void _onShader() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(GlassNavBar old) {
    super.didUpdateWidget(old);
    if (_drag == null && widget.index != _to.round()) {
      _animateTo(widget.index.toDouble());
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

  void _commit(int i) {
    if (i != widget.index) {
      HapticFeedback.selectionClick();
      widget.onChanged(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const pad = 6.0;
        final n = widget.items.length;
        final w = box.maxWidth, h = box.maxHeight;
        final slot = (w - pad * 2) / n;
        final lens = GlassLensDistortion.availableFor(blur: widget.blur);
        double posAt(double dx) =>
            ((dx - pad) / slot - 0.5).clamp(0.0, n - 1.0);
        final floating = widget.floatingLens;
        final over = floating && lens;

        // Distorsi lensa di belakang bar (semua Transparansi kaca; kaca
        // di atasnya tetap memburamkan sesuai persen): isi yang di-scroll
        // di belakang bar melengkung memanjang di tepi pil, tengah apa
        // adanya. Latar polos tetap polos.
        Widget bar(Widget child) => GlassLensDistortion(
          enabled: widget.blur,
          radius: h / 2,
          depth: h * 0.42,
          child: LiquidGlass(
            radius: h / 2,
            shadow: true,
            blur: widget.blur,
            // Lensa: isi yang lewat di belakang nav bar tampak terbias
            // (sedikit diperbesar) seperti di balik kaca. Blur cukup tebal
            // agar isi di belakang jadi warna lembut yang rapi, bukan teks
            // samar berbayang; tetap mengikuti Transparansi kaca. Dengan
            // distorsi lensa (shader): tanpa pembesaran tambahan.
            lens: lens ? 1.0 : 1.05,
            // Blur sendiri agar membaca hasil lensa, bukan latar bersama
            // yang diambil di kartu kaca pertama (bias hilang saat scroll).
            grouped: !lens,
            sigma: 18,
            // Content scrolls behind the bar: the overlay blur (thins with
            // the Transparency down to a light floor); the fill follows
            // [fill].
            blurScale: GlassMaterial.barBlurScale,
            dark: widget.dark,
            // Sewarna tema (putih / gelap), isi & blur ikut Transparansi
            // kaca (100% = tanpa blur; terang bening, gelap sedikit gelap).
            fill: widget.fill ?? GlassMaterial.themedFillOf(dark: widget.dark),
            child: child,
          ),
        );

        // Lensa pilihan + ikon. Mengambang: lensa kaca sendiri yang sedikit
        // lebih besar dari bar dan keluar dari tepinya.
        Widget content() => AnimatedBuilder(
          animation: Listenable.merge([_c, _bounce]),
          builder: (context, _) {
            final pos = _pos;
            final st = _stretch;
            final wob = _wobble;
            // At rest the highlight sits inside the bar, like the selected
            // item of the macOS Dock; only the lifted lens grows past it.
            final restW = slot;
            final restH = h - pad * 2;
            final lensW = restW * (1 + st) * (1 + wob);
            final lensH = restH * (1 - st * 0.22) * (1 - wob * 0.6);
            final cx = pad + slot * (pos + 0.5);
            return SizedBox(
              width: w,
              height: h,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: cx - lensW / 2,
                    top: (h - lensH) / 2,
                    width: lensW,
                    height: lensH,
                    child: floating
                        ? GlassKnob(
                            lifted: _pressed,
                            liftScale: _liftScale,
                            soft: true,
                          )
                        : AnimatedScale(
                            scale: _pressed && !GlassMaterial.solid ? 1.1 : 1,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            child: _Lens(
                              dark: widget.dark,
                              active: widget.active,
                              radius: lensH / 2,
                            ),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: pad),
                    child: Row(
                      children: [
                        for (var i = 0; i < n; i++)
                          Expanded(
                            child: _NavIcon(
                              item: widget.items[i],
                              t: (1 - (pos - i).abs()).clamp(0.0, 1.0),
                              active: widget.active,
                              inactive: widget.inactive,
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Lens above the icons: the selected icon and label show
                  // magnified and bent through it.
                  if (over)
                    Positioned(
                      left: cx - lensW / 2,
                      top: (h - lensH) / 2,
                      width: lensW,
                      height: lensH,
                      child: GlassKnob(
                        lifted: _pressed,
                        liftScale: _liftScale,
                        overContent: true,
                        soft: true,
                      ),
                    ),
                ],
              ),
            );
          },
        );

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _lift(),
          onTapCancel: _drop,
          onTapUp: (d) {
            final i = posAt(d.localPosition.dx).round();
            _drop(later: true);
            _animateTo(i.toDouble());
            _commit(i);
          },
          onHorizontalDragStart: (d) {
            _c.stop();
            _settle?.cancel();
            setState(() {
              _pressed = true;
              _drag = posAt(d.localPosition.dx);
            });
          },
          onHorizontalDragUpdate: (d) =>
              setState(() => _drag = posAt(d.localPosition.dx)),
          onHorizontalDragEnd: (_) {
            final i = (_drag ?? _to).round();
            _drop();
            _animateTo(i.toDouble());
            if (i != widget.index) _bounce.forward(from: 0);
            _commit(i);
          },
          child: SizedBox(
            width: w,
            height: h,
            // Distorsi lensa di belakang bar (semua Transparansi kaca; kaca
            // di atasnya tetap memburamkan sesuai persen): isi yang di-scroll
            // di belakang bar melengkung memanjang di tepi pil, tengah apa
            // adanya. Latar polos tetap polos.
            child: floating
                ? Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(child: bar(const SizedBox.expand())),
                      Positioned.fill(child: content()),
                    ],
                  )
                : bar(content()),
          ),
        );
      },
    );
  }
}

class _Lens extends StatelessWidget {
  const _Lens({required this.dark, required this.active, required this.radius});

  final bool dark;
  final Color active;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final solid = GlassMaterial.solid;
    // Kaca: lensa bening tanpa warna (bukan abu/hitam) di kedua tema, hanya
    // tepi berkilau yang menandai menu terpilih.
    final fill = solid
        ? GlassMaterial.flatten(
            dark
                ? Colors.white.withValues(alpha: 0.16)
                : Color.alphaBlend(
                    active.withValues(alpha: 0.10),
                    Colors.white.withValues(alpha: 0.70),
                  ),
            dark: dark,
            // Standar: di atas bar padat (lebih gelap/abu dari bar).
            over: dark ? const Color(0xFF1F2937) : const Color(0xFFEEF1F5),
          )
        : Colors.white.withValues(alpha: kGlassFill);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        border: solid
            ? Border.all(color: GlassMaterial.edge(dark: dark))
            : null,
      ),
      child: solid
          ? null
          : CustomPaint(foregroundPainter: _LensRim(radius, dark)),
    );
  }
}

/// Lift of the floating lens while pressed or dragged: a big clear bubble,
/// like the slider thumb, reaching past the bar it rests in.
const double _liftScale = GlassKnob.insetLiftScale;

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.item,
    required this.t,
    required this.active,
    required this.inactive,
  });

  final GlassNavItem item;
  final double t;
  final Color active, inactive;

  @override
  Widget build(BuildContext context) {
    final color = Color.lerp(inactive, active, t)!;
    final on = t > 0.5;
    final halo = glassLabelHalo(
      dark: Theme.of(context).brightness == Brightness.dark,
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          on ? item.activeIcon : item.icon,
          color: color,
          size: 24,
          shadows: halo,
        ),
        const SizedBox(height: 2),
        Text(
          item.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10,
            color: color,
            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            shadows: halo,
          ),
        ),
      ],
    );
  }
}

class _LensRim extends CustomPainter {
  const _LensRim(this.radius, this.dark);

  final double radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    paintGlassSheen(
      canvas,
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      rect,
      dark: dark,
      rim: true,
    );
  }

  @override
  bool shouldRepaint(_LensRim old) => old.radius != radius || old.dark != dark;
}
