import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show kTouchSlop;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/glass_colors.dart';
import '../appearance/glass_appearance.dart';
import 'glass_lens_distortion.dart';
import 'glass_press_glow.dart';
import 'glass_sticky_header.dart';
import 'liquid_glass.dart';

/// Isi tombol kaca: kaca bening penuh seperti lensa menu terpilih di nav
/// bar. Isinya setipis Transparansi kaca ([kGlassFill]), tanpa rona warna,
/// abu, atau warna pekat; warna tombol (biru brand, merah hapus, hijau
/// setuju) hanya dipakai untuk teks/ikon ([glassButtonLabel]).
/// Tampilan Standar: abu padat seperti sebelumnya ([GlassMaterial.flatten]).
Color glassButtonFill({required bool dark, bool pressed = false}) {
  if (GlassMaterial.solid) {
    return GlassMaterial.flatten(
      dark
          ? Colors.white.withValues(alpha: pressed ? 0.22 : 0.14)
          : const Color(0xFF767680).withValues(alpha: pressed ? 0.26 : 0.16),
      dark: dark,
    );
  }
  return Colors.white.withValues(alpha: kGlassFill + (pressed ? 0.10 : 0));
}

/// Warna teks/ikon tombol kaca: warna aksen yang bermakna (merah, hijau,
/// biru) dipertahankan sebagai warna teks; selain itu warna label biasa.
Color glassButtonLabel(Color? accent, {required bool dark}) {
  if (accent == null || accent.a == 0) {
    return dark ? Colors.white : const Color(0xFF111827);
  }
  final hsl = HSLColor.fromColor(accent);
  final colorful =
      hsl.saturation > 0.45 && hsl.lightness > 0.25 && hsl.lightness < 0.80;
  if (dark) {
    return colorful ? Color.lerp(accent, Colors.white, 0.25)! : Colors.white;
  }
  if (colorful || accent.computeLuminance() < 0.25) return accent;
  return const Color(0xFF111827);
}

/// Tepi tipis berkilau tombol kaca.
/// Kotak isian buatan sendiri (unggah file/foto, dsb.): di tampilan kaca
/// isi & tepinya sama persis dengan kolom isian kaca ([glassInputFillColor]
/// + [glassButtonRim]); Standar memakai [solidColor] & [solidBorder].
BoxDecoration glassFieldBox(
  BuildContext context, {
  required BorderRadius radius,
  required Color solidColor,
  Color? solidBorder,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (GlassDecor.isSolid(context)) {
    return BoxDecoration(
      color: solidColor,
      borderRadius: radius,
      border: solidBorder == null ? null : Border.all(color: solidBorder),
    );
  }
  return BoxDecoration(
    color: glassInputFillColor(dark: dark),
    borderRadius: radius,
    border: Border.fromBorderSide(glassButtonRim(dark: dark)),
  );
}

/// Garis tepi kolom isian: tepi berkilau di tampilan kaca, [solid] di
/// Standar.
BorderSide glassInputSide(BuildContext context, Color solid) =>
    GlassDecor.isSolid(context)
    ? BorderSide(color: solid)
    : glassButtonRim(dark: Theme.of(context).brightness == Brightness.dark);

BorderSide glassButtonRim({required bool dark}) => BorderSide(
  color: GlassMaterial.solid
      ? GlassMaterial.edge(dark: dark)
      : Colors.white.withValues(alpha: dark ? 0.16 : 0.75),
  // Glass: the same thin hairline as the glass edge ([paintGlassEdge]).
  width: GlassMaterial.solid ? 1 : 0.5,
);

/// Rona tombol utama (glassProminent iOS): hanya untuk tombol isi
/// (Elevated/Filled) yang latarnya warna aksen jelas. Warna brand (biru tua)
/// dicerahkan jadi biru kaca; merah/hijau (hapus, tolak, setujui) tetap
/// warnanya. Latar abu/putih/transparan = bukan tombol utama (null).
Color? glassProminentTint(Color? c) {
  if (c == null || c.a < 0.5) return null;
  final hsl = HSLColor.fromColor(c.withValues(alpha: 1));
  if (hsl.saturation < 0.25 || hsl.lightness < 0.12 || hsl.lightness > 0.8) {
    return null;
  }
  return lensTint(c, dark: false);
}

/// Tombol kaca ala iOS 26 (Liquid Glass):
/// * Tombol utama (Elevated/Filled berwarna aksen) = glassProminent: kaca
///   berwarna aksen (brand = biru) dengan teks putih.
/// * Lainnya (Outlined, latar abu/putih/transparan) = glass biasa: pil
///   bening tembus pandang, tepi tipis berkilau, warna asli tombol (mis.
///   merah untuk hapus) dipakai sebagai warna teks.
/// Keduanya tanpa bayangan dan punya status tekan ([GlassPressGlow]).
ButtonStyle glassButtonStyle(
  ButtonStyle style, {
  required bool dark,
  Color? fallback,
  bool outlined = false,
}) {
  final bg = style.backgroundColor;
  final fg = style.foregroundColor;
  final tint = outlined
      ? null
      : glassProminentTint(bg?.resolve(const {}) ?? fallback);
  final solid = GlassMaterial.solid;
  Color label(Set<WidgetState> states) {
    if (tint != null && !states.contains(WidgetState.disabled)) {
      return Colors.white;
    }
    final c = bg?.resolve(states) ?? fallback;
    final accent = (c != null && c.a > 0) ? c : fg?.resolve(states);
    final l = glassButtonLabel(accent, dark: dark);
    return states.contains(WidgetState.disabled)
        ? l.withValues(alpha: 0.38)
        : l;
  }

  return style.copyWith(
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      // Tampilan kaca: isi, kilau & tepi digambar [_GlassButtonSurface].
      if (!solid) return Colors.transparent;
      if (states.contains(WidgetState.disabled)) {
        return GlassMaterial.flatten(
          (dark ? Colors.white : const Color(0xFF767680)).withValues(
            alpha: 0.06,
          ),
          dark: dark,
        );
      }
      final pressed = states.contains(WidgetState.pressed);
      if (tint != null) {
        return pressed ? Color.lerp(tint, Colors.white, 0.16)! : tint;
      }
      return glassButtonFill(dark: dark, pressed: pressed);
    }),
    // Kaca sungguhan ala iOS 26: blur latar, kilau, tepi berkilau dan
    // distorsi lensa di tepi pil. Gaya yang sudah punya backgroundBuilder
    // sendiri tidak ditimpa.
    backgroundBuilder: solid || style.backgroundBuilder != null
        ? null
        : (context, states, child) => _GlassButtonSurface(
            states: states,
            tint: tint,
            dark: dark,
            child: child!,
          ),
    foregroundColor: WidgetStateProperty.resolveWith(label),
    iconColor: WidgetStateProperty.resolveWith(label),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    // Status tekan wajib untuk tombol buatan sendiri (HIG Liquid Glass):
    // cahaya menyala dari titik jari + tepi lebih terang selama ditekan.
    splashFactory: GlassPressGlow.splashFactory,
    elevation: const WidgetStatePropertyAll(0),
    shadowColor: const WidgetStatePropertyAll(Colors.transparent),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    side: solid
        ? WidgetStateProperty.resolveWith(
            (states) => tint != null && !states.contains(WidgetState.disabled)
                ? BorderSide.none
                : glassButtonRim(dark: dark),
          )
        // Tepi kaca digambar [_GlassButtonSurface].
        : const WidgetStatePropertyAll(BorderSide.none),
    // Glass: the button clips its background to this shape (Flutter does
    // so for every button with a backgroundBuilder), so it covers the
    // swollen surface of a held button; a plain pill cut the swell and its
    // glass edge off at the resting size.
    shape: WidgetStatePropertyAll(
      solid ? const StadiumBorder() : const _GlassButtonShape(),
    ),
  );
}

/// Pill outline of a glass button whose clip covers the button at its
/// fully swollen size ([_GlassButtonSurface] while held), centered like
/// [_Swell]. The resting surface paints inside it, so at rest it looks like
/// a [StadiumBorder].
class _GlassButtonShape extends StadiumBorder {
  const _GlassButtonShape({super.side});

  Rect _swollen(Rect rect) {
    final grow = rect.width > 0
        ? math.min(
            _GlassButtonSurface._pressedScale,
            1 + _GlassButtonSurface._pressedGrowth / rect.width,
          )
        : _GlassButtonSurface._pressedScale;
    return Rect.fromCenter(
      center: rect.center,
      width: rect.width * grow,
      height: rect.height * grow,
    );
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      super.getOuterPath(_swollen(rect), textDirection: textDirection);

  @override
  _GlassButtonShape copyWith({BorderSide? side}) =>
      _GlassButtonShape(side: side ?? this.side);

  @override
  bool operator ==(Object other) =>
      other is _GlassButtonShape && other.side == side;

  @override
  int get hashCode => Object.hash(_GlassButtonShape, side);
}

/// Permukaan tombol kaca (glass / glassProminent iOS 26) di belakang label:
/// [LiquidGlass] dengan blur sendiri di atas [GlassLensDistortion], jadi isi
/// yang lewat di belakang tombol tampak terbias di tepi pil dan diburamkan
/// sesuai Transparansi kaca. Tanpa blur: isi kaca lebih pekat
/// ([LiquidGlass]) agar label tetap terbaca.
class _GlassButtonSurface extends StatelessWidget {
  const _GlassButtonSurface({
    required this.states,
    required this.tint,
    required this.dark,
    required this.child,
  });

  final Set<WidgetState> states;
  final Color? tint;
  final bool dark;
  final Widget child;

  /// Lebar pita tepi yang dibiaskan lensa.
  static const double _lensDepth = 14;

  /// Size while pressed or held.
  static const double _pressedScale = 1.1;

  /// Most a pressed button grows in width (dp, both sides together).
  static const double _pressedGrowth = 16;

  @override
  Widget build(BuildContext context) {
    // Tombol di dalam kolom isian (mis. ikon lihat sandi di suffixIcon)
    // tetap polos: kolomnya sendiri sudah kaca.
    if (context.findAncestorWidgetOfExactType<InputDecorator>() != null) {
      return child;
    }
    final blur = GlassAppearanceScope.of(context).blurOn;
    final disabled = states.contains(WidgetState.disabled);
    final pressed = !disabled && states.contains(WidgetState.pressed);
    final t = disabled ? null : tint;
    // Kaca berwarna cukup pekat agar teks putih terbaca walau isi di
    // belakangnya tidak diburamkan (Transparansi 100%); ditekan = lebih
    // terang, seperti kaca yang menyala saat disentuh.
    final c = t == null || !pressed ? t : Color.lerp(t, Colors.white, 0.16)!;
    // Fixed control glass, not the Transparency setting: the button stays
    // glass (never solid, never invisible at 100%).
    final fill = GlassMaterial.controlFillOf(dark: dark);
    // Radius besar = pil (dibatasi setengah tinggi tombol saat digambar).
    const r = BorderRadius.all(Radius.circular(999));
    final surface = GlassLensDistortion(
      enabled: blur,
      radius: r.topLeft.x,
      depth: _lensDepth,
      // Di dalam potongan bentuk tombol: lapisan tidak dilebarkan.
      reach: 0,
      child: LiquidGlass(
        borderRadius: r,
        blur: blur,
        // Blur sendiri agar membaca hasil lensa (lihat [LiquidGlass.grouped]).
        grouped: false,
        blurScale: GlassMaterial.controlBlurScale,
        dark: dark,
        tint: c,
        colors: c == null
            ? null
            : [c.withValues(alpha: 0.94), c.withValues(alpha: 0.86)],
        fill: disabled ? fill * 0.5 : fill + (pressed ? 0.10 : 0),
        child: child,
      ),
    );
    // Held: the button swells like a glass bubble (iOS 26), then settles.
    return GlassPressSwell(pressed: pressed, child: surface);
  }
}

/// Swells [child] like a held glass button (iOS 26 glass bubble) while
/// [pressed], then settles back: small controls grow 10%, wide ones at most
/// 16 dp in all, so they keep clear of the sheet edge and their neighbours.
/// The theme buttons use it; wrap custom glass controls in it (chips, a
/// stepper pill) and drive [pressed] from their pressed state (e.g.
/// `InkWell.onHighlightChanged` or a `WidgetStatesController`).
///
/// The size is read while painting (no LayoutBuilder), so it works where
/// intrinsic sizes are asked (dialogs, OverflowBar). It paints outside its
/// own box: a parent that clips (a scroll view, a button's shape) needs
/// room for the swell. The Standard look never swells.
class GlassPressSwell extends StatelessWidget {
  const GlassPressSwell({
    super.key,
    required this.pressed,
    required this.child,
  });

  final bool pressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: pressed && !GlassMaterial.solid ? 1 : 0),
      duration: const Duration(milliseconds: 220),
      curve: pressed ? Curves.easeOutBack : Curves.easeOutCubic,
      child: child,
      builder: (context, v, child) => _Swell(
        t: v,
        maxScale: _GlassButtonSurface._pressedScale,
        maxGrowth: _GlassButtonSurface._pressedGrowth,
        child: child,
      ),
    );
  }
}

/// [GlassPressSwell] for controls without a pressed state of their own,
/// such as a glass text field: it swells while a finger rests on [child]
/// and settles when the finger lifts, or as soon as it moves past the touch
/// slop (the touch became a scroll or a text selection drag).
class GlassTouchSwell extends StatefulWidget {
  const GlassTouchSwell({super.key, required this.child});

  final Widget child;

  @override
  State<GlassTouchSwell> createState() => _GlassTouchSwellState();
}

class _GlassTouchSwellState extends State<GlassTouchSwell> {
  Offset? _down;

  void _set(Offset? down) {
    if ((down == null) != (_down == null)) {
      setState(() => _down = down);
    } else {
      _down = down;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (e) => _set(e.position),
      onPointerMove: (e) {
        final down = _down;
        if (down != null && (e.position - down).distance > kTouchSlop) {
          _set(null);
        }
      },
      onPointerUp: (_) => _set(null),
      onPointerCancel: (_) => _set(null),
      child: GlassPressSwell(pressed: _down != null, child: widget.child),
    );
  }
}

/// Scales its child around the center by up to [maxScale], and by at most
/// [maxGrowth] dp in width, at progress [t] (0 = normal size).
class _Swell extends SingleChildRenderObjectWidget {
  const _Swell({
    required this.t,
    required this.maxScale,
    required this.maxGrowth,
    super.child,
  });

  final double t;
  final double maxScale;
  final double maxGrowth;

  @override
  _RenderSwell createRenderObject(BuildContext context) =>
      _RenderSwell(t, maxScale, maxGrowth);

  @override
  void updateRenderObject(BuildContext context, _RenderSwell renderObject) {
    renderObject
      ..t = t
      ..maxScale = maxScale
      ..maxGrowth = maxGrowth;
  }
}

class _RenderSwell extends RenderProxyBox {
  _RenderSwell(this._t, this._maxScale, this._maxGrowth);

  double _t;
  set t(double v) {
    if (v == _t) return;
    _t = v;
    markNeedsPaint();
  }

  double _maxScale;
  set maxScale(double v) {
    if (v == _maxScale) return;
    _maxScale = v;
    markNeedsPaint();
  }

  double _maxGrowth;
  set maxGrowth(double v) {
    if (v == _maxGrowth) return;
    _maxGrowth = v;
    markNeedsPaint();
  }

  Matrix4 get _transform {
    final grow = size.width > 0
        ? math.min(_maxScale, 1 + _maxGrowth / size.width)
        : _maxScale;
    final s = 1 + (grow - 1) * _t;
    final c = size.center(Offset.zero);
    return Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(s, s, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    if (_t == 0) {
      layer = null;
      context.paintChild(child!, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      (context, offset) => context.paintChild(child!, offset),
      oldLayer: layer as TransformLayer?,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_t != 0) transform.multiply(_transform);
  }
}

/// Tombol aksi yang melayang di bawah halaman form (isi halaman di-scroll
/// sampai ke belakangnya). Kaca + blur nyala: isi yang lewat di belakangnya
/// diburamkan (kaca bening sesuai Transparansi kaca) agar tidak bertumpuk
/// dengan teks tombol. Tanpa blur / Standar: alas pil sewarna latar halaman.
///
/// Distorsi lensa seperti nav bar ([GlassLensDistortion]): isi halaman yang
/// lewat di belakang pil tampak melengkung memanjang di tepi-tepinya.
class GlassFloatingAction extends StatelessWidget {
  const GlassFloatingAction({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (!GlassMaterial.solid && GlassAppearanceScope.of(context).blurOn) {
      return LayoutBuilder(
        builder: (context, c) => GlassLensDistortion(
          // Pil: radius dibatasi setengah tinggi di shader.
          radius: 999,
          depth: c.hasBoundedHeight ? c.maxHeight * 0.42 : 20,
          child: ClipPath(
            clipper: const ShapeBorderClipper(shape: StadiumBorder()),
            child: BackdropFilter(
              // Over scrolling content: the overlay blur (thins with the
              // Transparency down to a light floor).
              filter: glassFilterOf(
                context,
                16,
                scale: GlassMaterial.barBlurScale,
              ),
              child: child,
            ),
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: dark ? GlassColors.darkBackground : GlassColors.lightBackground,
      ),
      child: child,
    );
  }
}

/// Isi kolom input / wadah kaca: kaca bening setipis Transparansi kaca
/// ([kGlassFill]), bukan abu. Standar: abu padat seperti sebelumnya.
Color glassInputFillColor({required bool dark}) => GlassMaterial.solid
    ? GlassMaterial.flatten(
        dark
            ? Colors.white.withValues(alpha: 0.07)
            : const Color(0xFF767680).withValues(alpha: 0.10),
        dark: dark,
      )
    : Colors.white.withValues(alpha: kGlassFill);

/// `fillColor` kolom input yang ditulis langsung di layar: semua warna
/// latar (putih/abu, termasuk latar sekunder yang ikut warna sistem /
/// Material You dan agak berona) diganti isi kaca bening. Hanya warna aksen
/// yang jelas (jenuh, mis. merah error) dipertahankan.
Color? glassInputFill(BuildContext context, Color? color) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (color == null) return glassInputFillColor(dark: dark);
  final hsl = HSLColor.fromColor(color.withValues(alpha: 1));
  final accent =
      hsl.saturation >= 0.35 && hsl.lightness > 0.25 && hsl.lightness < 0.80;
  return accent ? color : glassInputFillColor(dark: dark);
}

/// Warna menu (dropdown/popup): kaca hampir pekat (menu tidak bisa diblur).
Color glassMenuColor({required bool dark}) => GlassMaterial.flatten(
  dark
      ? const Color(0xFF1F2937).withValues(alpha: 0.94)
      : Colors.white.withValues(alpha: 0.94),
  dark: dark,
);

/// `dropdownColor` untuk `DropdownButton`.
Color? glassDropdownColor(BuildContext context, Color? color) {
  return glassMenuColor(dark: Theme.of(context).brightness == Brightness.dark);
}

/// [glassButtonStyle] untuk gaya tombol yang ditulis langsung di layar
/// (`ElevatedButton.styleFrom(...)`); tampilan Standar sama namun padat.
///
/// [dark] memaksa tombol versi gelap (teks terang) untuk tombol di atas
/// permukaan yang selalu gelap, mis. dialog di layar kamera presensi wajah.
ButtonStyle glassButton(
  BuildContext context,
  ButtonStyle style, {
  bool outlined = false,
  bool? dark,
}) {
  GlassAppearanceScope.of(context);
  return glassButtonStyle(
    style,
    dark: dark ?? Theme.of(context).brightness == Brightness.dark,
    outlined: outlined,
  );
}

/// Permukaan bottom sheet kaca: isi di belakang terlihat samar (blur),
/// isi tipis, tepi atas berkilau. Tanpa blur (HP kelas bawah) dibuat
/// pekat agar tetap terbaca.
class GlassSheetSurface extends StatelessWidget {
  const GlassSheetSurface({
    super.key,
    required this.child,
    this.showHandle = false,
    this.fill,
    this.floating = false,
  });

  final Widget child;
  final bool showHandle;

  /// iOS 26 style floating sheet: inset [floatingMargin] from the sides and
  /// the bottom of the screen, all corners rounded ([floatingRadius]), the
  /// glass edge all around and a soft shadow. false: the classic sheet,
  /// edge to edge with rounded top corners ([radius]).
  final bool floating;

  /// Kepekatan isi kaca pengganti [GlassMaterial.barFill] (mis.
  /// [GlassMaterial.themedFillOf] untuk sheet di atas peta).
  final double? fill;

  static const radius = BorderRadius.vertical(top: Radius.circular(28));

  /// Corners of a [floating] sheet.
  static const floatingRadius = BorderRadius.all(Radius.circular(38));

  /// Gap between a [floating] sheet and the sides and bottom of the screen.
  static const double floatingMargin = 8;

  /// Jarak bawah minimal isi sheet. HP navigasi gestur tanpa garis
  /// petunjuk (mis. Samsung) melaporkan inset bawah 0, sehingga isi terakhir
  /// sheet nyaris menempel ke tepi layar; HP tiga tombol/garis gestur sudah
  /// punya inset sendiri dan tidak berubah.
  static const double minBottomGap = 12;

  static const double _handleTop = 10, _handleHeight = 5, _handleBottom = 8;

  /// Height of the [dragHandle] row, its margins included.
  static const double dragHandleExtent =
      _handleTop + _handleHeight + _handleBottom;

  /// Garis pegangan sheet ([showHandle]). Publik agar sheet yang
  /// menggambarnya sendiri di dalam isinya (mis. Pengaturan > Tampilan,
  /// agar kaca judul menutup sampai tepi atas sheet) tampak sama persis.
  static Widget dragHandle({required bool dark}) => Center(
    child: Container(
      width: 36,
      height: _handleHeight,
      margin: const EdgeInsets.only(top: _handleTop, bottom: _handleBottom),
      decoration: BoxDecoration(
        color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(3),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final blur = GlassAppearanceScope.of(context).blurOn;
    final base = dark ? const Color(0xFF111827) : Colors.white;
    final shape = floating ? floatingRadius : radius;
    var mq = MediaQuery.of(context);
    if (floating) {
      // The margin already keeps the sheet off the screen edges: the content
      // only needs the rest of the safe area (e.g. above the home bar).
      EdgeInsets inside(EdgeInsets p) => EdgeInsets.fromLTRB(
        math.max(0, p.left - floatingMargin),
        p.top,
        math.max(0, p.right - floatingMargin),
        math.max(0, p.bottom - floatingMargin),
      );
      mq = mq.copyWith(
        padding: inside(mq.padding),
        viewPadding: inside(mq.viewPadding),
      );
    }
    final gap = (mq.viewInsets.bottom > 0 || mq.padding.bottom >= minBottomGap)
        ? 0.0
        : minBottomGap - mq.padding.bottom;
    // Padding selalu ada (nilainya saja yang berubah): bila dibuang saat
    // keyboard muncul, isi sheet dibangun ulang dan kolom input kehilangan
    // fokus, sehingga keyboard langsung menutup lagi (HP navigasi gestur).
    Widget child = Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: this.child,
    );
    if (floating) child = MediaQuery(data: mq, child: child);
    // Seperti menu Wi-Fi iOS/macOS: cukup tembus agar warna & bentuk di
    // belakang terlihat, blur menjaga teks tetap terbaca.
    final solid = GlassMaterial.solid;
    // Tanpa blur: pekat penuh agar isi di belakang tidak terlihat samar.
    // Modal glass (GlassMaterial.modalFill / modalBlurScale): the overlay
    // glass of the Transparency, at most that of 96%.
    final double a1 = (solid || !blur) ? 1 : (fill ?? GlassMaterial.modalFill);
    final double a2 = (solid || !blur) ? 1 : (fill ?? GlassMaterial.modalFill);
    Widget body = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            base.withValues(alpha: a1),
            base.withValues(alpha: a2),
          ],
        ),
      ),
      position: DecorationPosition.background,
      child: CustomPaint(
        foregroundPainter: _SheetRimPainter(
          dark,
          solid: solid,
          shape: shape,
          topOnly: !floating,
        ),
        child: showHandle
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  dragHandle(dark: dark),
                  Flexible(
                    child: _SheetScrollLens(blur: blur, child: child),
                  ),
                ],
              )
            : _SheetScrollLens(blur: blur, child: child),
      ),
    );
    if (blur) {
      body = BackdropFilter(
        // Blur only: the sheet keeps the theme's glass color (a boosted
        // saturation turned it blue over the light theme's page).
        filter: glassFilterOf(
          context,
          28,
          scale: GlassMaterial.modalBlurScale,
          saturate: false,
        ),
        child: body,
      );
    }
    // Distorsi lensa di tepi sheet (sama seperti nav bar): halaman di
    // belakang modal tampak melengkung di tepi atas & kiri-kanannya, ikut
    // bergerak saat sheet digeser naik/turun.
    Widget sheet = GlassLensDistortion(
      enabled: blur,
      radius: shape.topLeft.x,
      edges: floating ? LensEdges.all : GlassLensDistortion.sheetEdges,
      depth: 24,
      child: ClipRRect(
        borderRadius: shape,
        child: GlassLensFrame(child: _GlassSheetScope(child: body)),
      ),
    );
    if (floating) {
      sheet = Padding(
        padding: const EdgeInsets.fromLTRB(
          floatingMargin,
          0,
          floatingMargin,
          floatingMargin,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.30 : 0.12),
                blurRadius: 24,
                // Outer only: the glass stays clear inside.
                blurStyle: BlurStyle.outer,
              ),
            ],
          ),
          child: sheet,
        ),
      );
    }
    return sheet;
  }
}

/// Bilah kaca di tepi atas area scroll di dalam bottom sheet ([GlassBar],
/// sama seperti header Persetujuan): saat isi sheet sudah di-scroll, isi
/// yang masuk ke belakangnya diburamkan dan melengkung memanjang di tepi
/// bawahnya (distorsi lensa seperti nav bar). Muncul perlahan saat mulai
/// di-scroll, hilang di posisi paling atas. Mengikuti daftar vertikal terdekat (judul tetap di atas daftar
/// tidak ikut terdistorsi).
class _SheetScrollLens extends StatefulWidget {
  const _SheetScrollLens({required this.blur, required this.child});

  final bool blur;
  final Widget child;

  @override
  State<_SheetScrollLens> createState() => _SheetScrollLensState();
}

class _SheetScrollLensState extends State<_SheetScrollLens> {
  /// Height of the bar, all of it refracting (dp): as wide as the band of
  /// fixed headers ([GlassBar.lensDepthFor] a header ~86 dp tall).
  static const double _depth = 36;

  bool _scrolled = false;
  Rect? _viewport;
  bool _measuring = false;

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final scrolled = n.metrics.extentBefore > 0.5;
    final target = n.context;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    // Posisi daftar diukur setelah frame (bukan saat layout berjalan).
    if (!_measuring && target != null) {
      _measuring = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _measuring = false;
        if (!mounted || !target.mounted) return;
        final box = target.findRenderObject() as RenderBox?;
        final self = context.findRenderObject() as RenderBox?;
        if (box == null || self == null || !box.hasSize || !box.attached) {
          return;
        }
        final rect = box.localToGlobal(Offset.zero, ancestor: self) & box.size;
        if (rect != _viewport) setState(() => _viewport = rect);
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final content = NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: widget.child,
    );
    final vp = _viewport;
    final on = widget.blur && !GlassMaterial.solid;
    // Susunan tetap sama (blur nyala/mati) agar state isi sheet tidak
    // hilang; passthrough menjaga ukuran isi persis seperti tanpa Stack.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        content,
        if (on && vp != null && vp.height > _depth * 2)
          Positioned(
            left: vp.left,
            top: vp.top,
            width: vp.width,
            height: _depth,
            // Bilah kaca seperti header Persetujuan: muncul saat isi
            // di-scroll; isi yang masuk ke belakangnya diburamkan dan
            // melengkung di tepi bawahnya (lensa + garis kilau).
            child: IgnorePointer(
              child: GlassBar(
                scrolled: _scrolled,
                lensDepth: _depth,
                fill: GlassMaterial.modalFill,
                blurScale: GlassMaterial.modalBlurScale,
                child: const SizedBox.expand(),
              ),
            ),
          ),
      ],
    );
  }
}

/// Penanda: isi berada di dalam [GlassSheetSurface] (lembar kaca bawaan
/// [showAppModalBottomSheet]), yang sudah menggambar permukaan, tepi
/// berkilau, dan sudutnya sendiri.
class _GlassSheetScope extends InheritedWidget {
  const _GlassSheetScope({required super.child});

  @override
  bool updateShouldNotify(_GlassSheetScope oldWidget) => false;
}

/// Latar isi bottom sheet buatan sendiri. Di dalam [GlassSheetSurface]
/// tidak menggambar apa pun (null): permukaan kedua di atas lembar kaca
/// membuat dua garis tepi bergeser ("modal dobel"). Di luar itu (mis.
/// `showModalBottomSheet` biasa) sama dengan [GlassDecor.surface].
Decoration? sheetDecoration(
  BuildContext context, {
  Color? color,
  BorderRadiusGeometry? borderRadius,
  List<BoxShadow>? boxShadow,
}) {
  if (context.getInheritedWidgetOfExactType<_GlassSheetScope>() != null) {
    return null;
  }
  return GlassDecor.surface(
    context,
    color: color,
    borderRadius: borderRadius,
    boxShadow: boxShadow,
  );
}

class _SheetRimPainter extends CustomPainter {
  const _SheetRimPainter(
    this.dark, {
    this.solid = false,
    this.shape = GlassSheetSurface.radius,
    this.topOnly = true,
  });

  final bool dark;
  final bool solid;
  final BorderRadius shape;

  /// Light on the top edge only (classic edge-to-edge sheet).
  final bool topOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = shape.toRRect(rect).deflate(0.6);
    if (solid) {
      // Padat: garis tepi tipis biasa, tanpa kilau.
      canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = GlassMaterial.edge(dark: dark),
      );
      return;
    }
    // Edge-to-edge sheet: light on the top edge only, lines down the tall
    // sides read as a border frame. Floating sheet: the glass edge all
    // around, like a pane of glass.
    paintGlassEdge(canvas, rr, rect, dark: dark, topOnly: topOnly);
  }

  @override
  bool shouldRepaint(_SheetRimPainter old) =>
      old.dark != dark ||
      old.solid != solid ||
      old.shape != shape ||
      old.topOnly != topOnly;
}

/// Pengganti `showModalBottomSheet`: sheet kaca (Liquid Glass: tembus
/// pandang + blur; Standar: bentuk sama, padat).
///
/// [floating] (default): the glass sheet floats like iOS 26 sheets, inset
/// from the sides and bottom of the screen with all corners rounded
/// ([GlassSheetSurface.floating]). false keeps the edge-to-edge sheet.
Future<T?> showAppModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
  String? barrierLabel,
  double? elevation,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  Color? barrierColor,
  bool isScrollControlled = false,
  bool useRootNavigator = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  bool useSafeArea = false,
  RouteSettings? routeSettings,
  AnimationController? transitionAnimationController,
  Offset? anchorPoint,
  AnimationStyle? sheetAnimationStyle,
  double? glassFill,
  bool floating = true,
}) {
  final glass = GlassDecor.isGlass(context);
  final dark = Theme.of(context).brightness == Brightness.dark;
  final overNative = NativeViewBackdrop.present(context);
  // Warna latar khusus (bukan putih/abu netral) tetap dihormati.
  final customBg =
      backgroundColor != null &&
      backgroundColor.a > 0 &&
      !isNeutralSurface(backgroundColor, dark: dark);
  if (!glass || customBg) {
    return showModalBottomSheet<T>(
      context: context,
      builder: overNative
          ? (ctx) => NativeViewBackdrop(child: Builder(builder: builder))
          : builder,
      backgroundColor: backgroundColor,
      barrierLabel: barrierLabel,
      elevation: elevation,
      shape: shape,
      clipBehavior: clipBehavior,
      constraints: constraints,
      barrierColor: barrierColor,
      isScrollControlled: isScrollControlled,
      useRootNavigator: useRootNavigator,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      useSafeArea: useSafeArea,
      routeSettings: routeSettings,
      transitionAnimationController: transitionAnimationController,
      anchorPoint: anchorPoint,
      sheetAnimationStyle: sheetAnimationStyle,
    );
  }
  final handle =
      showDragHandle ??
      Theme.of(context).bottomSheetTheme.showDragHandle ??
      false;
  return showModalBottomSheet<T>(
    context: context,
    // Builder: isi dibangun dengan context di dalam lembar kaca, agar
    // [sheetDecoration] tahu permukaannya sudah digambar (tanpa tepi dobel).
    builder: (ctx) {
      final sheet = GlassSheetSurface(
        showHandle: handle,
        fill: glassFill,
        floating: floating,
        child: Builder(builder: builder),
      );
      // Sheet tampil di atas peta native layar pembukanya (lihat
      // [NativeViewBackdrop]).
      return overNative ? NativeViewBackdrop(child: sheet) : sheet;
    },
    backgroundColor: Colors.transparent,
    barrierLabel: barrierLabel,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: floating
          ? GlassSheetSurface.floatingRadius
          : GlassSheetSurface.radius,
    ),
    clipBehavior: Clip.none,
    constraints: constraints,
    // Penghalang lebih tipis agar halaman di belakang tetap terlihat.
    barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.22),
    isScrollControlled: isScrollControlled,
    useRootNavigator: useRootNavigator,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: false,
    useSafeArea: useSafeArea,
    routeSettings: routeSettings,
    transitionAnimationController: transitionAnimationController,
    anchorPoint: anchorPoint,
    sheetAnimationStyle: sheetAnimationStyle,
  );
}

/// Pengganti `showDialog`. In the glass look the dialog is a pane of glass
/// like the macOS menus: only the page right behind the dialog is blurred,
/// the rest of the page stays sharp under the barrier. Its tint and blur
/// are the modal glass, like modal sheets: they follow the Transparency
/// setting up to 96% and stay there above it ([GlassMaterial.modalFill],
/// [GlassMaterial.modalBlurScale]).
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
}) {
  final appearance = GlassAppearanceScope.of(context);
  final glass = GlassDecor.isGlass(context);
  final overNative = NativeViewBackdrop.present(context);
  return showDialog<T>(
    context: context,
    builder: (ctx) {
      Widget dialog = glass && appearance.blurOn
          ? _DialogBackdrop(
              // Blur only, like modal sheets: the theme's glass color.
              filter: glassFilter(
                28,
                scale: GlassMaterial.modalBlurScale,
                plain: true,
              ),
              child: builder(ctx),
            )
          : builder(ctx);
      return overNative ? NativeViewBackdrop(child: dialog) : dialog;
    },
    barrierDismissible: barrierDismissible,
    barrierColor:
        barrierColor ?? (glass ? Colors.black.withValues(alpha: 0.25) : null),
    barrierLabel: barrierLabel,
    useSafeArea: useSafeArea,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    anchorPoint: anchorPoint,
  );
}

/// Blurs the page only behind the dialog's own surface: the first
/// [RenderPhysicalShape] below it (the [Material] of [Dialog]), clipped to
/// its shape. Without one (a custom dialog), the whole area is blurred.
class _DialogBackdrop extends SingleChildRenderObjectWidget {
  const _DialogBackdrop({required this.filter, super.child});

  final ui.ImageFilter filter;

  @override
  _RenderDialogBackdrop createRenderObject(BuildContext context) =>
      _RenderDialogBackdrop(filter);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderDialogBackdrop renderObject,
  ) {
    renderObject.filter = filter;
  }
}

class _RenderDialogBackdrop extends RenderProxyBox {
  _RenderDialogBackdrop(this._filter);

  ui.ImageFilter _filter;
  set filter(ui.ImageFilter v) {
    if (v == _filter) return;
    _filter = v;
    markNeedsPaint();
  }

  final _clip = LayerHandle<ClipPathLayer>();
  final _backdrop = LayerHandle<BackdropFilterLayer>();

  @override
  bool get alwaysNeedsCompositing => child != null;

  static RenderPhysicalShape? _surface(RenderObject from) {
    RenderPhysicalShape? found;
    void visit(RenderObject o) {
      if (found != null) return;
      if (o is RenderPhysicalShape) {
        found = o;
        return;
      }
      o.visitChildren(visit);
    }

    from.visitChildren(visit);
    return found;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    final surface = _surface(child);
    final Path path;
    if (surface != null && surface.hasSize && surface.clipper != null) {
      path = surface.clipper!
          .getClip(surface.size)
          .transform(surface.getTransformTo(this).storage);
    } else {
      path = Path()..addRect(Offset.zero & size);
    }
    _backdrop.layer ??= BackdropFilterLayer();
    _backdrop.layer!.filter = _filter;
    _clip.layer = context.pushClipPath(
      needsCompositing,
      offset,
      path.getBounds(),
      path,
      (context, offset) =>
          context.pushLayer(_backdrop.layer!, (_, _) {}, offset),
      oldLayer: _clip.layer,
    );
    context.paintChild(child, offset);
  }

  @override
  void dispose() {
    _clip.layer = null;
    _backdrop.layer = null;
    super.dispose();
  }
}

/// Close button of a floating glass sheet ([GlassSheetSurface.floating]): a
/// glass circle ([size]) for the sheet's top right corner, [inset] from the
/// top and the side, where it is concentric with the corner (its center on
/// the center of the corner arc), like iOS 26 sheets. Place it with
/// `Positioned(top: inset, right: inset)` in a header that starts at the
/// sheet's top edge (draw [GlassSheetSurface.dragHandle] in that header and
/// open the sheet without its own handle), and start the title at
/// [titleTopFor] so its first line is centered on the button.
class GlassSheetCloseButton extends StatelessWidget {
  const GlassSheetCloseButton({
    super.key,
    required this.tooltip,
    this.onPressed,
  });

  /// Tooltip and screen reader label, e.g. "Close".
  final String tooltip;

  /// Null: closes the sheet ([Navigator.maybePop]).
  final VoidCallback? onPressed;

  /// Diameter of the button (dp), a full touch target.
  static const double size = 44;

  /// Gap from the top and from the side of the sheet (dp).
  static final double inset =
      GlassSheetSurface.floatingRadius.topRight.x - size / 2;

  /// Space to keep free on the right of a title beside the button.
  static final double trailingSpace = inset + size + 8;

  /// Top padding of a title in [style] so its first line is centered on the
  /// button, never under the drag handle (large text sizes).
  static double titleTopFor(BuildContext context, TextStyle? style) {
    final line =
        MediaQuery.textScalerOf(context).scale(style?.fontSize ?? 22) *
        (style?.height ?? 1.2);
    return math.max(
      GlassSheetSurface.dragHandleExtent,
      inset + size / 2 - line / 2,
    );
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed ?? () => Navigator.maybePop(context),
    style: IconButton.styleFrom(
      fixedSize: const Size.square(size),
      minimumSize: const Size.square(size),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: const Icon(Icons.close_rounded, size: 22),
  );
}
