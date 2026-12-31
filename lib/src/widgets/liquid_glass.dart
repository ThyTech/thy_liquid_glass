import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/glass_colors.dart';
import '../appearance/glass_appearance.dart';
import 'glass_modal.dart';
import 'native_view_backdrop.dart';

export 'native_view_backdrop.dart';

List<double> _saturation(double s) {
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final ir = (1 - s) * r, ig = (1 - s) * g, ib = (1 - s) * b;
  return [
    ir + s, ig, ib, 0, 0, //
    ir, ig + s, ib, 0, 0, //
    ir, ig, ib + s, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

/// Kepekatan isi kaca Liquid Glass (kartu, sheet, nav bar, modal) di tema
/// terang & gelap, mis. 0,05 = 95% transparan (bawaan). Diatur pengguna lewat
/// Pengaturan > Tampilan > Transparansi kaca ([GlassMaterial.fill]). Bentuk
/// kaca terlihat dari tepi berkilau dan blur, bukan dari isinya. Tanpa blur /
/// Standar tetap pekat.
double get kGlassFill => GlassMaterial.fill;

/// Blur + warna sedikit lebih jenuh, seperti kaca iOS.
/// [sigma] adalah blur penuh (Transparansi kaca 90%); makin bening pilihan
/// pengguna, makin tipis blurnya ([GlassMaterial.blurScale], atau [scale]
/// untuk pratinjau di Pengaturan > Tampilan).
ui.ImageFilter glassFilter(double sigma, {double? scale, bool plain = false}) {
  final s = sigma * (scale ?? GlassMaterial.blurScale);
  if (plain) {
    return ui.ImageFilter.blur(sigmaX: s, sigmaY: s, tileMode: TileMode.mirror);
  }
  // Saturation first, blur last: Impeller blurs on a smaller texture and
  // scales it back up smoothly, but a color filter applied after the blur
  // runs on that small texture and shows it as blocks. The color matrix is
  // linear, so the order does not change the colors.
  return ui.ImageFilter.compose(
    outer: ui.ImageFilter.blur(sigmaX: s, sigmaY: s, tileMode: TileMode.mirror),
    inner: ui.ColorFilter.matrix(_saturation(1.7)),
  );
}

/// [glassFilter] untuk kaca di [context]: di atas peta native iOS
/// ([NativeViewBackdrop.limited]) blur murni tanpa saturasi, karena iOS
/// hanya bisa memburamkan platform view dengan filter blur murni.
/// [saturate] false: blur only, for glass over moving content (sheets,
/// dialogs, fixed headers) so it keeps the theme's color instead of a
/// boosted color of what is behind it.
ui.ImageFilter glassFilterOf(
  BuildContext context,
  double sigma, {
  double? scale,
  bool saturate = true,
}) => glassFilter(
  sigma,
  scale: scale,
  plain: !saturate || NativeViewBackdrop.limited(context),
);

/// Bahan permukaan kaca. Tata letak & bentuk Liquid Glass dipakai di kedua
/// tampilan; tampilan Standar (HP lemah) hanya mengganti bahannya menjadi
/// padat: warna normal tanpa tembus pandang, kilau, maupun blur.
abstract final class GlassMaterial {
  /// True = tampilan Standar (padat). Diatur di `LiquidGlassBuilder` setiap gaya
  /// tampilan berubah, sebelum tema dibuat.
  static bool solid = false;

  /// Kepekatan isi kaca (0 = bening penuh); lihat [kGlassFill]. Diatur di
  /// `LiquidGlassBuilder` dari pilihan Transparansi kaca, sebelum tema dibuat.
  static double fill = 0.05;

  /// Pengali blur kaca dari Transparansi kaca (90% = 1, 100% = 0,2). Isi
  /// kaca 0–10% hampir tidak terasa di bawah blur kuat, jadi blur ikut
  /// menipis agar slider terlihat jelas. Diatur di `LiquidGlassBuilder`.
  static double blurScale = 0.6;

  /// Fill & blur multiplier of glass over content that moves behind it
  /// (AppBar, fixed headers, a sheet's fixed title, the nav bar, floating
  /// bars, modal sheets, dialogs): the Transparency fill like glass cards,
  /// and a blur that thins with it down to a light floor
  /// (`GlassAppearance.stickyFill` / `stickyBlurScale`). Set by
  /// `LiquidGlassBuilder`.
  static double barFill = 0.05;
  static double barBlurScale = 0.6;

  /// Fill & blur multiplier of modal glass (modal sheets with their fixed
  /// title and scroll bar, dialogs): the overlay glass of the Transparency,
  /// at most that of 96% (`GlassAppearance.modalFill` / `modalBlurScale`).
  /// Set by `LiquidGlassBuilder`.
  static double modalFill = 0.24;
  static double modalBlurScale = 0.43;

  /// Isi kaca sewarna tema (putih di tema terang, gelap di tema gelap) pada
  /// Transparansi kaca 90%: kontrol & panel di atas peta dan tab bar bawah.
  static const double themedFillMax = 0.60;

  /// Isi kaca sewarna tema gelap pada Transparansi kaca 100%: tetap sedikit
  /// gelap agar terasa tema gelap (isi terang di belakangnya, mis. peta,
  /// tidak membuat kaca tampak seperti tema terang).
  static const double themedFillDarkMin = 0.25;

  /// Isi kaca bertema sekarang, ikut Transparansi kaca (rata di antaranya):
  /// - terang: 90% → [themedFillMax], 95% → 0,30, 100% → 0 (bening, hanya
  ///   tepi kaca);
  /// - gelap: 90% → [themedFillMax], 95% → 0,425, 100% →
  ///   [themedFillDarkMin].
  static double themedFillOf({required bool dark}) =>
      themedFillFor(fill: fill, dark: dark);

  /// [themedFillOf] untuk isi kaca [fill] tertentu, mis. dari nilai slider
  /// pratinjau Transparansi kaca (`GlassAppearance.fillAt`), bukan yang dipakai.
  static double themedFillFor({required double fill, required bool dark}) {
    final t = (fill / GlassAppearance.fillAt(GlassAppearance.minTransparency))
        .clamp(0.0, 1.0);
    final min = dark ? themedFillDarkMin : 0.0;
    return min + (themedFillMax - min) * t;
  }

  /// Glass of controls (buttons, switch / slider / segmented thumbs, the
  /// nav lens): fixed at the default Transparency (95%) instead of
  /// following the setting, so a control always reads as glass, never as a
  /// solid white pill and never as invisible clear glass at 100%.
  static double controlFillOf({required bool dark}) =>
      themedFillFor(fill: GlassAppearance.fillAt(95), dark: dark);

  /// [controlFillOf] for clear (white) glass controls such as chips and
  /// steppers ([GlassDecor.clearSurface] `alpha`): the same in the light
  /// theme; in the dark theme a faint white lift
  /// ([controlClearFillDark]), because white glass at the dark control fill
  /// turns into a light grey pill under white labels.
  static double controlClearFillOf({required bool dark}) =>
      dark ? controlClearFillDark : controlFillOf(dark: false);

  /// Dark theme fill of [controlClearFillOf].
  static const double controlClearFillDark = 0.12;

  /// Fill of a control knob while lifted (pressed / dragged): clearer than
  /// [controlFillOf], never fully clear.
  static const double controlLiftedFill = 0.10;

  /// Blur factor of controls, fixed like [controlFillOf].
  static double get controlBlurScale => GlassAppearance.blurScaleAt(95);

  /// Permukaan acuan untuk meratakan warna tembus pandang.
  static Color base({required bool dark}) =>
      dark ? GlassColors.darkBackgroundSecondary : GlassColors.lightCard;

  /// Warna tembus pandang → warna padat setara (hanya di tampilan Standar).
  /// Transparan penuh tetap transparan.
  static Color flatten(Color c, {required bool dark, Color? over}) {
    if (!solid || c.a >= 1 || c.a == 0) return c;
    return Color.alphaBlend(c, over ?? base(dark: dark));
  }

  /// Garis tepi tipis permukaan padat (pengganti tepi berkilau).
  static Color edge({required bool dark}) =>
      dark ? const Color(0xFF374151) : const Color(0xFFE5E7EB);
}

/// Soft halo behind a label or icon on clear glass (nav bar, segmented
/// control): white in the light theme, black in the dark theme, so the
/// label stays readable over any color behind the glass without making the
/// glass dense. None in the Standard look (solid surfaces).
List<Shadow>? glassLabelHalo({required bool dark}) => GlassMaterial.solid
    ? null
    : [
        Shadow(
          color: (dark ? Colors.black : Colors.white).withValues(
            alpha: dark ? 0.6 : 0.8,
          ),
          blurRadius: 6,
        ),
      ];

/// Permukaan padat (tampilan Standar): isi rata + garis tepi tipis, tanpa
/// kilau. [tint] memberi rona warna (mis. lingkaran ikon kategori).
void paintSolidSurface(
  Canvas canvas,
  RRect rr, {
  required bool dark,
  Color? tint,
  bool edge = true,
}) {
  var fill = GlassMaterial.base(dark: dark);
  if (tint != null) {
    fill = Color.alphaBlend(tint.withValues(alpha: dark ? 0.24 : 0.12), fill);
  }
  canvas.drawRRect(rr, Paint()..color = fill);
  if (edge) {
    canvas.drawRRect(
      rr.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = tint != null
            ? Color.alphaBlend(
                tint.withValues(alpha: dark ? 0.30 : 0.22),
                GlassMaterial.edge(dark: dark),
              )
            : GlassMaterial.edge(dark: dark),
    );
  }
}

/// Sudut kaca lebih bulat dari kartu standar (12 → 18, 8 → 13, 16 → 22).
BorderRadius glassRadius(BorderRadiusGeometry? radius) {
  final r = (radius ?? BorderRadius.zero).resolve(TextDirection.ltr);
  Radius grow(Radius c) {
    final x = c.x;
    if (x <= 4) return c;
    return Radius.circular(math.min(x + 6, x * 1.6));
  }

  return BorderRadius.only(
    topLeft: grow(r.topLeft),
    topRight: grow(r.topRight),
    bottomLeft: grow(r.bottomLeft),
    bottomRight: grow(r.bottomRight),
  );
}

/// Glass edge in the iOS 26 / macOS style: not a drawn outline but the
/// thin, soft rim of a piece of glass (like the macOS menus and Control
/// Center). A thin hairline of light (0.5 dp) runs around the edge,
/// brightest along the top, very faint on the sides (so it never reads as a
/// border frame) and a little brighter again along the bottom.
/// Inside it a very faint bevel (light at the top, shade at the bottom)
/// gives the glass a hint of volume without looking like plastic.
///
/// The light is translucent white ([glow] to override), so it takes the
/// color of whatever is behind the glass, and contrast follows the
/// light/dark theme. [strength] scales the light (stronger on very clear
/// glass). [topOnly] keeps the light on the top edge and its corners, for
/// tall glass that rises from the bottom (sheets): lines down its long
/// sides would read as a border frame.
void paintGlassEdge(
  Canvas canvas,
  RRect rr,
  Rect rect, {
  required bool dark,
  double strength = 1,
  Color glow = Colors.white,
  bool topOnly = false,
}) {
  Color lit(double a) => glow.withValues(alpha: math.min(1.0, a * strength));
  // [topOnly]: the light stays on the top edge and its rounded corners and
  // fades out within [_topEdgeReach] down the sides.
  final f = (_topEdgeReach / math.max(rect.height, 1)).clamp(0.0, 1.0);
  // Light from above: bright along the top and bottom edges, faint on the
  // left and right sides.
  Shader specular(double a) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: topOnly
        ? [lit(a), lit(a * 0.45), lit(0)]
        : [lit(a), lit(a * 0.2), lit(a * 0.2), lit(a * 0.45)],
    stops: topOnly ? [0, f * 0.5, f] : const [0, 0.35, 0.65, 1],
  ).createShader(rect);
  // Bevel band: a narrow, soft rim, narrower on small shapes so it never
  // fills them.
  final band = (rect.shortestSide * 0.15).clamp(2.0, 6.0);
  final shade = dark ? Colors.black : const Color(0xFF0F172A);

  canvas.save();
  canvas.clipRRect(rr);
  // Convex bevel: lit along the top, shaded along the bottom; the left and
  // right sides stay neutral.
  canvas.drawRRect(
    rr.deflate(band / 2),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = band
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, band * 0.6)
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: topOnly
            ? [lit(dark ? 0.10 : 0.25), lit(0)]
            : [
                lit(dark ? 0.10 : 0.25),
                lit(0),
                shade.withValues(alpha: 0),
                shade.withValues(alpha: dark ? 0.14 : 0.03),
              ],
        stops: topOnly ? [0, f] : const [0, 0.45, 0.55, 1],
      ).createShader(rect),
  );
  // Specular hairline right on the edge: thin and translucent, not a
  // border line.
  canvas.drawRRect(
    rr.deflate(_edgeLine / 2),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _edgeLine
      ..shader = specular(dark ? 0.36 : 0.7),
  );
  canvas.restore();
}

/// How far down the sides the light of a [paintGlassEdge] with `topOnly`
/// reaches (dp): past the rounded top corners of a sheet.
const double _topEdgeReach = 64;

/// Width of the specular hairline of [paintGlassEdge] and of the light
/// theme's dark hairline (dp): thin, so the edge reads as glass and not as
/// a drawn border.
const double _edgeLine = 0.5;

/// Kilau atas ([rim] false) atau tepi kaca bergradasi ([rim] true).
void paintGlassSheen(
  Canvas canvas,
  RRect rr,
  Rect rect, {
  required bool dark,
  required bool rim,
}) {
  if (!rim) {
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [
            Colors.white.withValues(alpha: dark ? 0.10 : 0.40),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    return;
  }
  paintGlassEdge(canvas, rr, rect, dark: dark);
}

/// Dekorasi kaca tanpa blur (hampir gratis): gradasi isi, kilau atas, dan
/// tepi berkilau. Bisa dipakai di mana pun `BoxDecoration` dipakai.
@immutable
class GlassDecoration extends Decoration {
  const GlassDecoration({
    required this.color,
    this.borderRadius = BorderRadius.zero,
    this.shape = BoxShape.rectangle,
    this.gradient,
    this.border,
    this.dark = false,
    this.clear = false,
    this.fill = 1.0,
    this.alpha,
  });

  final Color color;
  final BorderRadius borderRadius;
  final BoxShape shape;
  final Gradient? gradient;
  final BoxBorder? border;
  final bool dark;

  /// Kaca bening ala iOS (kartu notifikasi): isi hampir transparan, tanpa
  /// kilau 3D, hanya tepi berkilau. Untuk permukaan netral (putih/abu).
  final bool clear;

  /// Ketebalan isi kaca bening (1 = normal). Kecil = lebih tembus pandang
  /// dengan tepi berkilau lebih tegas (mis. lingkaran ikon kategori).
  final double fill;

  /// Kepekatan isi kaca bening pengganti [kGlassFill] (mis.
  /// [GlassMaterial.barFill] untuk sheet Beranda). Null = [kGlassFill].
  final double? alpha;

  BorderRadius _radiusFor(Rect rect) => shape == BoxShape.circle
      ? BorderRadius.circular(rect.shortestSide / 2)
      : borderRadius;

  RRect _rrect(Rect rect) {
    if (shape == BoxShape.circle) {
      return RRect.fromRectAndRadius(
        Rect.fromCircle(center: rect.center, radius: rect.shortestSide / 2),
        Radius.circular(rect.shortestSide / 2),
      );
    }
    return borderRadius.toRRect(rect);
  }

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      Path()..addRRect(_rrect(rect));

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) =>
      _rrect(Offset.zero & size).contains(position);

  @override
  EdgeInsetsGeometry get padding => border?.dimensions ?? EdgeInsets.zero;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _GlassBoxPainter(this);

  @override
  bool operator ==(Object other) =>
      other is GlassDecoration &&
      other.color == color &&
      other.borderRadius == borderRadius &&
      other.shape == shape &&
      other.gradient == gradient &&
      other.border == border &&
      other.dark == dark &&
      other.clear == clear &&
      other.fill == fill &&
      other.alpha == alpha;

  @override
  int get hashCode => Object.hash(
    color,
    borderRadius,
    shape,
    gradient,
    border,
    dark,
    clear,
    fill,
    alpha,
  );
}

class _GlassBoxPainter extends BoxPainter {
  _GlassBoxPainter(this.decoration);

  final GlassDecoration decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;
    final d = decoration;
    final rect = offset & size;
    final rr = d._rrect(rect);
    if (GlassMaterial.solid) {
      _paintSolid(canvas, rect, rr, d);
      return;
    }
    if (d.clear && d.gradient == null) {
      paintClearGlass(
        canvas,
        rr,
        rect,
        dark: d.dark,
        fill: d.fill,
        alpha: d.alpha,
        tint: isNeutralSurface(d.color, dark: d.dark) ? null : d.color,
      );
      _paintBorder(canvas, rect, d);
      return;
    }
    final a = d.color.a;
    // Warna pekat & gelap (mis. kartu presensi biru) tetap pekat dengan
    // gradasi kedalaman; warna terang/transparan sedikit tembus seperti kaca.
    final solidDark = a > 0.95 && d.color.computeLuminance() < 0.5;
    // Kaca putih di tema terang dibuat tembus agar warna latar gradasi
    // terlihat samar di dalamnya (inilah yang membuatnya tampak kaca).
    final frosted = !d.dark && a > 0.95 && d.color.computeLuminance() > 0.8;
    final fill = Paint()
      ..shader =
          (d.gradient ??
                  LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: solidDark
                        ? [d.color, Color.lerp(d.color, Colors.black, 0.18)!]
                        : frosted
                        ? [
                            d.color.withValues(alpha: 0.80),
                            d.color.withValues(alpha: 0.58),
                          ]
                        : [
                            d.color.withValues(alpha: a * 0.97),
                            d.color.withValues(alpha: a * 0.90),
                          ],
                  ))
              .createShader(rect);
    canvas.drawRRect(rr, fill);
    // Permukaan berwarna gelap/pekat (mis. kartu presensi biru, tombol
    // hijau) memakai kilau tipis agar warnanya tidak pudar.
    final base = d.gradient is LinearGradient
        ? (d.gradient! as LinearGradient).colors.first
        : d.color;
    final subtle = d.dark || (base.a > 0.6 && base.computeLuminance() < 0.5);
    paintGlassSheen(canvas, rr, rect, dark: subtle, rim: false);
    if (!d.dark && !subtle && d.border == null) {
      // Tema terang: garis tepi tipis agar kaca putih tidak menyatu dengan
      // latar terang (kilau putih saja tidak terlihat).
      canvas.drawRRect(
        rr.deflate(_edgeLine / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _edgeLine
          ..color = const Color(0xFF0F172A).withValues(alpha: 0.07),
      );
    }
    if (d.border != null) {
      _paintBorder(canvas, rect, d);
    } else {
      paintGlassSheen(canvas, rr, rect, dark: subtle, rim: true);
    }
  }

  /// Tampilan Standar: bentuk sama, isi padat, tanpa kilau.
  static void _paintSolid(
    Canvas canvas,
    Rect rect,
    RRect rr,
    GlassDecoration d,
  ) {
    final g = d.gradient;
    if (g is LinearGradient) {
      canvas.drawRRect(
        rr,
        Paint()
          ..shader = LinearGradient(
            begin: g.begin,
            end: g.end,
            stops: g.stops,
            colors: [
              for (final c in g.colors) GlassMaterial.flatten(c, dark: d.dark),
            ],
          ).createShader(rect),
      );
    } else if (g != null) {
      canvas.drawRRect(rr, Paint()..shader = g.createShader(rect));
    } else if (d.clear || isNeutralSurface(d.color, dark: d.dark)) {
      final neutral = isNeutralSurface(d.color, dark: d.dark);
      paintSolidSurface(
        canvas,
        rr,
        dark: d.dark,
        tint: neutral ? null : d.color,
        edge: d.border == null,
      );
    } else {
      canvas.drawRRect(
        rr,
        Paint()..color = GlassMaterial.flatten(d.color, dark: d.dark),
      );
    }
    _paintBorder(canvas, rect, d);
  }

  static void _paintBorder(Canvas canvas, Rect rect, GlassDecoration d) {
    final border = d.border;
    if (border == null) return;
    // Border tidak seragam (mis. hanya sisi kiri) tidak boleh diberi radius.
    final uniform = border is! Border || border.isUniform;
    border.paint(
      canvas,
      rect,
      shape: d.shape,
      borderRadius:
          d.shape == BoxShape.circle ||
              !uniform ||
              d.borderRadius == BorderRadius.zero
          ? null
          : d._radiusFor(rect),
    );
  }
}

/// Kaca bening ala iOS: isi tipis rata (latar tetap terlihat), tepi
/// berkilau terang di sudut kiri-atas & kanan-bawah, redup di tengah sisi.
void paintClearGlass(
  Canvas canvas,
  RRect rr,
  Rect rect, {
  required bool dark,
  Color? tint,
  double fill = 1.0,
  double? alpha,
}) {
  if (GlassMaterial.solid) {
    paintSolidSurface(canvas, rr, dark: dark, tint: tint);
    return;
  }
  final a = alpha ?? kGlassFill;
  var colors = [
    Colors.white.withValues(alpha: a),
    Colors.white.withValues(alpha: a),
  ];
  if (tint != null) {
    // Rona warna tipis (mis. ikon kategori) di dalam kaca bening.
    colors = [
      Color.alphaBlend(tint.withValues(alpha: dark ? 0.26 : 0.16), colors[0]),
      Color.alphaBlend(tint.withValues(alpha: dark ? 0.16 : 0.10), colors[1]),
    ];
  }
  if (fill != 1.0) {
    colors = [for (final c in colors) c.withValues(alpha: c.a * fill)];
  }
  // Tepi lebih tegas bila isi tipis (kaca sangat bening).
  final rim = fill < 1.0 ? 1.35 : 1.0;
  canvas.drawRRect(
    rr,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(rect),
  );
  paintGlassEdge(canvas, rr, rect, dark: dark, strength: rim);
}

/// Warna permukaan netral (kartu putih/abu) yang di tampilan kaca diganti
/// kaca bening. Warna aksen (biru, hijau, dsb.) tetap pekat.
bool isNeutralSurface(Color c, {required bool dark}) {
  if (c.a < 0.95) return false;
  final opaque = c.withValues(alpha: 1);
  if (dark) {
    const neutrals = [
      0xFF111827, // darkBackground
      0xFF1F2937, // darkBackgroundSecondary
      0xFF374151, // darkCard
      0xFF4B586E, // darkBackgroundHover
      0xFF121212,
      0xFF1E1E1E,
      0xFF2C2C2C,
      0xFF424242,
      0xFF303030,
      0xFF212121,
      0xFF1C2128,
      0xFF0F172A,
      0xFF2D333B,
    ];
    return neutrals.contains(opaque.toARGB32());
  }
  return opaque.computeLuminance() > 0.80;
}

/// Satu pintu untuk dekorasi kartu/permukaan: `BoxDecoration` biasa di
/// tampilan Standar, [GlassDecoration] (tanpa bayangan, sudut lebih bulat)
/// di tampilan Liquid Glass.
class GlassDecor {
  GlassDecor._();

  /// Tata letak kaca dipakai di KEDUA tampilan (Liquid Glass & Standar);
  /// bedanya hanya bahan permukaan ([GlassMaterial.solid]). Tetap
  /// mendaftarkan ketergantungan ke [GlassAppearanceScope] agar widget dibangun
  /// ulang saat gaya tampilan diganti.
  static bool isGlass(BuildContext context) {
    GlassAppearanceScope.of(context);
    return true;
  }

  /// True di tampilan Standar: permukaan padat, tanpa tembus pandang.
  static bool isSolid(BuildContext context) =>
      !GlassAppearanceScope.of(context).isGlass;

  static Decoration surface(
    BuildContext context, {
    Color? color,
    BorderRadiusGeometry? borderRadius,
    List<BoxShadow>? boxShadow,
    BoxBorder? border,
    Gradient? gradient,
    BoxShape shape = BoxShape.rectangle,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = color ?? (dark ? GlassColors.darkCard : GlassColors.lightCard);
    if (gradient == null && _isTintedWash(c)) {
      // Warna aksen tembus tipis (mis. badge jabatan, latar ikon biru 10%):
      // kaca bening beronakan warnanya, bukan lapisan warna tipis yang di
      // atas latar gradasi tampak abu/kusam.
      return GlassDecoration(
        color: lensTint(c, dark: dark),
        borderRadius: glassRadius(borderRadius),
        shape: shape,
        border: border,
        dark: dark,
        clear: true,
      );
    }
    return GlassDecoration(
      color: c,
      borderRadius: glassRadius(borderRadius),
      shape: shape,
      gradient: gradient,
      border: border,
      dark: dark,
      // Warna netral pekat, atau isi kaca bawaan tema (putih [kGlassFill],
      // mis. warna kartu tema) = kaca bening tanpa kilau putih di atas.
      clear:
          gradient == null &&
          (isNeutralSurface(c, dark: dark) ||
              (c.a <= kGlassFill + 0.001 &&
                  isNeutralSurface(c.withValues(alpha: 1), dark: false))),
    );
  }

  /// Warna aksen (bukan abu/putih) dengan alpha kecil: dipakai sebagai rona.
  static bool _isTintedWash(Color c) {
    if (c.a == 0 || c.a > 0.35) return false;
    return HSLColor.fromColor(c.withValues(alpha: 1)).saturation >= 0.08;
  }

  /// Tombol buatan sendiri (Container + GestureDetector): di tampilan kaca
  /// sama dengan tombol tema kaca (warna tembus pandang, pil, tepi
  /// berkilau); di tampilan Standar sama dengan [surface].
  static Decoration button(
    BuildContext context, {
    required Color color,
    BorderRadiusGeometry? borderRadius,
    List<BoxShadow>? boxShadow,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ShapeDecoration(
      color: glassButtonFill(dark: dark),
      shape: StadiumBorder(side: glassButtonRim(dark: dark)),
    );
  }

  /// Warna teks/ikon untuk tombol buatan sendiri yang memakai [button].
  static Color buttonLabel(
    BuildContext context, {
    required Color color,
    required Color standard,
  }) {
    return glassButtonLabel(
      color,
      dark: Theme.of(context).brightness == Brightness.dark,
    );
  }

  /// Lapisan tembus tipis (mis. putih 20%) di atas permukaan berwarna, yang
  /// isinya ikon/teks putih (lingkaran ikon tombol Clock Out, badge
  /// terkunci). Kaca: sama dengan [surface]. Standar: warnanya digambar apa
  /// adanya (tetap tembus); [surface] menjadikannya kartu pekat sehingga
  /// ikon/teks putih di atasnya tidak terlihat.
  static Decoration overlay(
    BuildContext context, {
    required Color color,
    BorderRadiusGeometry? borderRadius,
    List<BoxShadow>? boxShadow,
    BoxShape shape = BoxShape.rectangle,
  }) {
    if (isSolid(context)) {
      return BoxDecoration(
        color: color,
        borderRadius: shape == BoxShape.circle ? null : borderRadius,
        boxShadow: boxShadow,
        shape: shape,
      );
    }
    return surface(
      context,
      color: color,
      borderRadius: borderRadius,
      boxShadow: boxShadow,
      shape: shape,
    );
  }

  /// Pilihan aktif (segmen, chip, tanggal, jenis pengajuan): konsepnya sama
  /// dengan lensa menu terpilih di nav bar. Kaca bening setipis Transparansi
  /// kaca dengan tepi berkilau, diberi rona tipis warna aksennya ([tint]);
  /// bukan warna pekat. Teks/ikon di atasnya pakai [selectedLabel].
  /// Standar: permukaan padat dengan rona yang sama.
  static Decoration lens(
    BuildContext context, {
    Color? tint,
    required BorderRadius borderRadius,
    BoxShape shape = BoxShape.rectangle,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final t = tint == null ? null : lensTint(tint, dark: dark);
    return GlassDecoration(
      color: t ?? (dark ? GlassColors.darkCard : GlassColors.lightCard),
      clear: true,
      // Rona sedikit lebih tegas dari kaca biasa agar pilihan terbaca.
      fill: t == null ? 1.0 : 1.5,
      dark: dark,
      shape: shape,
      borderRadius: glassRadius(borderRadius),
    );
  }

  /// Wadah / pilihan yang tidak aktif: kaca bening netral (isi sesuai
  /// Transparansi kaca + tepi berkilau), sama dengan bar nav bar. [alpha]
  /// replaces the fill, e.g. [GlassMaterial.controlClearFillOf] for a control
  /// that is glass like the theme buttons.
  static Decoration clearSurface(
    BuildContext context, {
    required BorderRadius borderRadius,
    BoxShape shape = BoxShape.rectangle,
    double? alpha,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return GlassDecoration(
      color: dark ? GlassColors.darkCard : GlassColors.lightCard,
      clear: true,
      dark: dark,
      shape: shape,
      borderRadius: glassRadius(borderRadius),
      alpha: alpha,
    );
  }

  /// Warna teks/ikon di atas [lens]: warna aksennya (tema gelap: dicerahkan).
  static Color selectedLabel(BuildContext context, Color tint) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Terang: warna aslinya (biru tua brand tetap biru tua, kontras tinggi).
    return glassButtonLabel(
      dark ? lensTint(tint, dark: true) : tint,
      dark: dark,
    );
  }

  /// Wadah kontrol segmen / tab pil (mis. Menunggu · Semua · Disetujui):
  /// kaca bening netral.
  static Decoration segmentTrack(
    BuildContext context, {
    required Color color,
    required BorderRadius borderRadius,
  }) => clearSurface(context, borderRadius: borderRadius);

  /// Pilihan aktif di kontrol segmen: lensa kaca ([lens]) beronakan [color].
  /// Tidak aktif: transparan.
  static Decoration segmentThumb(
    BuildContext context, {
    required bool active,
    required Color color,
    required BorderRadius borderRadius,
  }) {
    if (!active) {
      return BoxDecoration(borderRadius: glassRadius(borderRadius));
    }
    return lens(context, tint: color, borderRadius: borderRadius);
  }

  /// Chip filter (mis. Semua · Izin · Cuti): dipilih = lensa kaca ([lens])
  /// beronakan [selectedColor], lainnya = kaca bening netral ([alpha]:
  /// its fill, see [clearSurface]).
  static Decoration chip(
    BuildContext context, {
    required bool selected,
    required Color selectedColor,
    required Color color,
    required BorderRadius borderRadius,
    double? alpha,
  }) {
    if (selected) {
      return lens(context, tint: selectedColor, borderRadius: borderRadius);
    }
    return clearSurface(context, borderRadius: borderRadius, alpha: alpha);
  }

  /// Warna teks pilihan aktif kontrol segmen.
  static Color segmentActiveText(
    BuildContext context, {
    required Color standard,
  }) => selectedLabel(context, GlassColors.primary);

  /// Strip di dalam kartu (mis. baris tanggal): abu bening di tampilan kaca.
  static Decoration inset(
    BuildContext context, {
    required Color color,
    required BorderRadius borderRadius,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: glassInputFillColor(dark: dark),
      borderRadius: glassRadius(borderRadius),
    );
  }

  /// Bayangan hanya di tampilan Standar; kaca tidak memakai bayangan.
  static List<BoxShadow>? shadow(BuildContext context, List<BoxShadow> s) =>
      null;

  /// Radius: lebih bulat di tampilan kaca.
  static BorderRadius radius(BuildContext context, BorderRadius r) =>
      glassRadius(r);
}

/// Permukaan kaca sebagai widget. Dengan [blur], isi di belakangnya
/// dikaburkan (mahal: hanya untuk elemen yang ada konten bergerak di
/// belakangnya, mis. bilah navigasi). Tanpa blur dibuat hampir pekat agar
/// isi di belakang tidak terbaca.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.radius = 24,
    this.borderRadius,
    this.blur = false,
    this.sigma = 14,
    this.tint,
    this.colors,
    this.dark = false,
    this.shadow = false,
    this.lens = 1.0,
    this.fill,
    this.blurScale,
    this.grouped = true,
    this.saturate = true,
    this.edge = 1.0,
  });

  final Widget child;
  final double radius;
  final BorderRadius? borderRadius;
  final bool blur;
  final double sigma;

  /// Pembesaran isi di belakang kaca (hanya dengan [blur]), mis. 1,12:
  /// benda yang lewat di belakangnya tampak membesar & bergeser seperti
  /// dilihat lewat lensa kaca (pembiasan Liquid Glass). 1 = tanpa lensa.
  final double lens;
  final Color? tint;
  final List<Color>? colors;
  final bool dark;
  final bool shadow;

  /// Kepekatan isi kaca berblur tanpa rona, pengganti [kGlassFill] (mis.
  /// [GlassMaterial.themedFillOf] untuk tab bar bawah).
  final double? fill;

  /// Pengali blur pengganti [GlassMaterial.blurScale] (mis.
  /// [GlassMaterial.barBlurScale] untuk tab bar bawah: tetap buram walau
  /// Transparansi kaca 100%).
  final double? blurScale;

  /// Blur membaca latar bersama [BackdropGroup] (hemat untuk banyak kartu).
  /// Latar bersama itu diambil di kaca bergrup pertama, sebelum lapisan
  /// [GlassLensDistortion] di belakang kaca ini tergambar, sehingga
  /// biasnya hilang. Kaca di atas lensa memakai false: blur sendiri yang
  /// membaca hasil lensa.
  final bool grouped;

  /// The blur boosts the colors behind (iOS glass). false keeps them as
  /// they are, e.g. for a clear lens over a label ([GlassKnob.overContent]),
  /// where the boost would turn soft gradients behind into bands.
  final bool saturate;

  /// Strength of the glass edge ([paintGlassEdge]): 1 = normal, below 1 a
  /// fainter hairline without the dark outline of the light theme (e.g. the
  /// soft nav highlight, [GlassKnob.soft]), 0 = no edge at all.
  final double edge;

  @override
  Widget build(BuildContext context) {
    final r = borderRadius ?? BorderRadius.circular(radius);
    final base = tint ?? (dark ? const Color(0xFF1F2937) : Colors.white);
    final tinted = tint != null;
    if (GlassMaterial.solid) {
      // Tampilan Standar: bentuk sama, isi padat, garis tepi tipis.
      return DecoratedBox(
        decoration: BoxDecoration(
          color: colors != null
              ? GlassMaterial.flatten(colors!.first, dark: dark)
              : base.withValues(alpha: 1),
          borderRadius: r,
          border: Border.all(color: GlassMaterial.edge(dark: dark)),
          boxShadow: shadow
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.30 : 0.10),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: child,
      );
    }
    final double a1, a2;
    if (blur) {
      a1 = tinted ? 0.56 : (fill ?? kGlassFill);
      a2 = tinted ? 0.40 : (fill ?? kGlassFill);
    } else {
      // Tanpa blur: tetap sedikit tembus agar tidak terlihat datar, namun
      // cukup pekat agar isi di belakang tidak mengganggu teks.
      a1 = 0.80;
      a2 = tinted ? 0.68 : 0.72;
    }
    Widget body = CustomPaint(
      // Kaca bening (tanpa rona): tanpa kilau putih di separuh atas agar
      // tetap [kGlassFill] tembus pandang; tepi berkilau tetap ada.
      painter: _SheenPainter(
        r,
        dark,
        rim: false,
        sheen: tinted,
        hairline: !dark && edge >= 1,
      ),
      foregroundPainter: edge > 0
          ? _SheenPainter(r, dark, rim: true, edge: edge)
          : null,
      child: child,
    );
    body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              colors ??
              [base.withValues(alpha: a1), base.withValues(alpha: a2)],
        ),
      ),
      child: body,
    );
    if (blur && lens > 1) {
      // Lensa + blur dalam satu filter (isi di belakang diperbesar dari
      // tengah lalu diburamkan): satu lapisan, tanpa artefak kotak-kotak
      // dari dua backdrop yang saling membaca.
      body = ClipRRect(
        borderRadius: r,
        child: Stack(
          children: [
            Positioned.fill(
              child: _GlassLens(
                scale: lens,
                // Sigma akhir (sudah dikali pengali blur).
                sigma: sigma * (blurScale ?? GlassMaterial.blurScale),
              ),
            ),
            body,
          ],
        ),
      );
    } else if (blur) {
      final filter = saturate
          ? glassFilterOf(context, sigma, scale: blurScale)
          : glassFilter(sigma, scale: blurScale, plain: true);
      body = ClipRRect(
        borderRadius: r,
        child: grouped
            ? BackdropFilter.grouped(filter: filter, child: body)
            : BackdropFilter(filter: filter, child: body),
      );
    }
    if (shadow) {
      body = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.30 : 0.10),
              blurRadius: 16,
              // Tanpa geser: BlurStyle.outer tidak menggambar di dalam bentuk
              // bayangan, jadi bayangan yang digeser ke bawah menyisakan
              // jalur terang di bawah kaca yang tampak seperti kartu kedua.
              blurStyle: BlurStyle.outer,
            ),
          ],
        ),
        child: body,
      );
    }
    return body;
  }
}

/// Lensa kaca: isi di belakang area ini diperbesar [scale] kali dari
/// tengahnya (matriks, seperti `RawMagnifier`) lalu diburamkan [sigma]
/// ([glassFilter]), dalam satu BackdropFilter.
class _GlassLens extends LeafRenderObjectWidget {
  const _GlassLens({required this.scale, required this.sigma});

  final double scale;
  final double sigma;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGlassLens(scale, sigma);

  @override
  void updateRenderObject(BuildContext context, _RenderGlassLens r) => r
    ..scale = scale
    ..sigma = sigma;
}

class _RenderGlassLens extends RenderBox {
  _RenderGlassLens(this._scale, this._sigma);

  double _sigma;
  set sigma(double v) {
    if (v == _sigma) return;
    _sigma = v;
    markNeedsPaint();
  }

  double _scale;
  set scale(double v) {
    if (v == _scale) return;
    _scale = v;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = offset + size.center(Offset.zero);
    final s = _scale;
    // q → c + s·(q − c): isi di sekitar tengah diperbesar s kali.
    final m = Float64List.fromList([
      s, 0, 0, 0, //
      0, s, 0, 0, //
      0, 0, 1, 0, //
      c.dx * (1 - s), c.dy * (1 - s), 0, 1,
    ]);
    final filter = ui.ImageFilter.compose(
      outer: glassFilter(_sigma, scale: 1),
      inner: ui.ImageFilter.matrix(m, filterQuality: FilterQuality.medium),
    );
    final l = layer as BackdropFilterLayer?;
    if (l == null) {
      layer = BackdropFilterLayer(filter: filter);
    } else {
      l.filter = filter;
    }
    context.pushLayer(layer!, (_, _) {}, offset);
  }
}

class _SheenPainter extends CustomPainter {
  const _SheenPainter(
    this.radius,
    this.dark, {
    required this.rim,
    this.sheen = true,
    this.hairline = false,
    this.edge = 1.0,
  });

  final BorderRadius radius;
  final bool dark;
  final bool rim;

  /// Strength of the edge when [rim] ([LiquidGlass.edge]).
  final double edge;

  /// Kilau putih separuh atas (hanya bila [rim] false).
  final bool sheen;
  final bool hairline;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = radius.toRRect(rect);
    if (rim) {
      paintGlassEdge(canvas, rr, rect, dark: dark, strength: edge);
    } else if (sheen) {
      paintGlassSheen(canvas, rr, rect, dark: dark, rim: false);
    }
    if (hairline) {
      canvas.drawRRect(
        rr.deflate(_edgeLine / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _edgeLine
          ..color = const Color(0xFF0F172A).withValues(alpha: 0.07),
      );
    }
  }

  @override
  bool shouldRepaint(_SheenPainter old) =>
      old.radius != radius ||
      old.dark != dark ||
      old.rim != rim ||
      old.sheen != sheen ||
      old.hairline != hairline ||
      old.edge != edge;
}

/// Rona kaca untuk warna aksen. Warna gelap/kusam (mis. biru tua brand)
/// dibuat cerah dengan hue yang sama: rona tipis warna gelap terlihat abu,
/// bukan berwarna. Tema gelap lebih cerah lagi agar terlihat di latar gelap.
/// Warna netral (abu) tidak diubah.
Color lensTint(Color c, {required bool dark}) {
  var hsl = HSLColor.fromColor(c.withValues(alpha: 1));
  if (hsl.saturation < 0.08) return c;
  if (hsl.saturation < 0.6) hsl = hsl.withSaturation(0.75);
  final minL = dark ? 0.62 : 0.50;
  if (hsl.lightness < minL) hsl = hsl.withLightness(minL);
  return hsl.toColor();
}

/// Isi rata lensa pilihan aktif ([GlassDecor.lens]) untuk tempat yang hanya
/// menerima `Color` (mis. latar tombol / SegmentedButton yang dipilih).
/// Standar: warna padat setara.
Color glassLensFill(Color tint, {required bool dark}) => GlassMaterial.flatten(
  Color.alphaBlend(
    lensTint(tint, dark: dark).withValues(alpha: dark ? 0.30 : 0.20),
    Colors.white.withValues(alpha: kGlassFill),
  ),
  dark: dark,
);

/// Isi kaca bening seperti bar navigasi: putih tembus pandang (gelap: abu
/// tembus pandang), boleh diberi rona [tint] tipis.
List<Color> clearGlassColors({Color? tint, required bool dark}) {
  final base = dark
      ? [
          const Color(0xFF1F2937).withValues(alpha: kGlassFill),
          const Color(0xFF1F2937).withValues(alpha: kGlassFill),
        ]
      : [
          Colors.white.withValues(alpha: kGlassFill),
          Colors.white.withValues(alpha: kGlassFill),
        ];
  if (tint == null) return base;
  return [
    Color.alphaBlend(tint.withValues(alpha: dark ? 0.30 : 0.18), base[0]),
    Color.alphaBlend(tint.withValues(alpha: dark ? 0.14 : 0.08), base[1]),
  ];
}

/// Kaca bening seperti bar navigasi (isi tembus pandang, kilau atas, tepi
/// berkilau). Tanpa blur: dipakai di atas permukaan yang sudah kaca.
class ClearGlass extends StatelessWidget {
  const ClearGlass({
    super.key,
    required this.child,
    this.tint,
    this.radius = 20,
    this.circle = false,
    this.airy = false,
    this.fill = 1.0,
  });

  final Widget child;
  final Color? tint;
  final double radius;
  final bool circle;

  /// Hampir tanpa isi: latar di belakang tetap terlihat jelas, hanya diblur
  /// dan diberi tepi berkilau (seperti lensa bar navigasi). Pakai untuk
  /// elemen besar yang berdiri sendiri, mis. ilustrasi onboarding.
  final bool airy;

  /// Lihat [GlassDecoration.fill].
  final double fill;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final r = BorderRadius.circular(radius);
    Widget body = DecoratedBox(
      decoration: GlassDecoration(
        color: tint ?? (dark ? GlassColors.darkCard : GlassColors.lightCard),
        clear: true,
        fill: fill,
        dark: dark,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? BorderRadius.zero : r,
      ),
      child: child,
    );
    if (airy && GlassAppearanceScope.of(context).blurOn) {
      // Latar di belakang dibaurkan sedikit, seperti kaca sungguhan.
      final filtered = BackdropFilter.grouped(
        filter: glassFilterOf(context, 10),
        child: body,
      );
      body = circle
          ? ClipOval(child: filtered)
          : ClipRRect(borderRadius: r, child: filtered);
    }
    return body;
  }
}
