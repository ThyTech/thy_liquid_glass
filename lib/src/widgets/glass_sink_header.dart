import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/glass_colors.dart';
import '../appearance/glass_appearance.dart';
import 'glass_lens_distortion.dart';
import 'glass_sticky_header.dart' show GlassBar, scrolledUnderFrom;
import 'liquid_glass.dart';

/// Header tetap di atas isi yang di-scroll, dengan efek "tenggelam" yang
/// sama dengan sheet Beranda (salinan `_SheetBody`/`_SinkGlass` di
/// `home_bottom_sheet.dart`; dipakai sheet Pengaturan > Tampilan). Kaca ([overlayHeader], blur nyala): header melayang di
/// atas isi, sehingga isi yang di-scroll lewat di belakangnya memudar ke
/// atas di bawah kaca buram, dengan distorsi lensa di tepi bawah header
/// (isi & blur mengikuti Pengaturan > Tampilan > Transparansi kaca). Tanpa
/// blur / Standar: header di atas isi seperti biasa.
///
/// [bodyBuilder] menerima jarak atas yang harus diberikan isi agar mulai di
/// bawah header (0 bila header tidak melayang).
class GlassSinkHeader extends StatefulWidget {
  const GlassSinkHeader({
    super.key,
    required this.overlayHeader,
    required this.dark,
    required this.header,
    required this.bodyBuilder,
    this.headerExtent,
    this.expand = true,
    this.glassUnderHeader = false,
    this.transparency,
    this.divider = false,
  });

  /// A hairline ([GlassColors.hairlineFor]) under [header] that separates
  /// the title from the content, always shown.
  final bool divider;

  /// Bila [glassUnderHeader]: nilai Transparansi kaca (90–100) yang dipakai
  /// kaca judul, mis. nilai slider pratinjau di sheet Tampilan, sehingga
  /// kaca judul ikut berubah saat slider digeser. Null = nilai yang sedang
  /// dipakai aplikasi ([GlassMaterial]).
  final ValueListenable<int?>? transparency;

  final bool overlayHeader;
  final bool dark;
  final Widget header;
  final Widget Function(BuildContext context, double headerExtent) bodyBuilder;

  /// Tinggi area header: rentang isi memudar saat di-scroll ke atas. Null =
  /// diukur dari [header] (mis. judul yang tingginya ikut ukuran teks HP).
  final double? headerExtent;

  /// Tanpa header melayang: true = isi mengisi sisa tinggi (sheet setinggi
  /// tetap), false = setinggi isinya (sheet setinggi isi).
  final bool expand;

  /// False (seperti sheet Beranda, header berupa garis pegangan): kaca
  /// buram memudar mulai sepertiga atas sampai 1,6x tinggi header. True
  /// (header berupa judul): kaca liquid seperti nav bar seluas header tanpa
  /// garis tepi (sewarna tema, blur ikut Transparansi kaca), isi yang masuk
  /// melengkung di batas bawah judul (distorsi lensa).
  final bool glassUnderHeader;

  @override
  State<GlassSinkHeader> createState() => _GlassSinkHeaderState();
}

class _GlassSinkHeaderState extends State<GlassSinkHeader> {
  bool _scrolled = false;
  double _measured = 0;

  bool _onScroll(Notification n) {
    final scrolled = scrolledUnderFrom(n);
    if (scrolled != null && scrolled != _scrolled && mounted) {
      setState(() => _scrolled = scrolled);
    }
    return false;
  }

  void _onHeaderSize(Size size) {
    if (!mounted || size.height == _measured) return;
    setState(() => _measured = size.height);
  }

  /// [GlassSinkHeader.header] with the [GlassSinkHeader.divider] under it.
  Widget get _header => widget.divider
      ? Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.header,
            Divider(
              height: 1,
              thickness: 1,
              color: GlassColors.hairlineFor(dark: widget.dark),
            ),
          ],
        )
      : widget.header;

  @override
  Widget build(BuildContext context) {
    if (!widget.overlayHeader) {
      final body = widget.bodyBuilder(context, 0);
      return Column(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header,
          widget.expand ? Expanded(child: body) : Flexible(child: body),
        ],
      );
    }
    // Area header melayang di atas isi. Saat isi di-scroll ke belakangnya,
    // isi memudar dan menghilang mulus di tepi atas (tidak terlihat masuk ke
    // kotak/bar). Hanya isi yang memudar (tanpa lapisan blur yang membentuk
    // pita): latar sheet tetap utuh, sehingga tepi kiri-kanan tetap normal.
    final extent = widget.headerExtent ?? _measured;
    final header = widget.headerExtent == null
        ? _SizeReporter(onSize: _onHeaderSize, child: _header)
        : _header;
    return Stack(
      children: [
        Positioned.fill(
          child: NotificationListener<Notification>(
            onNotification: _onScroll,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _scrolled ? 1.0 : 0.0),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              // Struktur widget tetap sama (posisi scroll tidak hilang);
              // saat belum di-scroll gradasinya putih penuh (tanpa efek).
              child: widget.bodyBuilder(context, extent),
              // No mask layer while it would change nothing (title glass,
              // or not scrolled yet): glass inside the body (control
              // thumbs, buttons) must blur the page behind the sheet, and a
              // mask layer would give it only the body's own pixels (a
              // grey thumb instead of glass, unlike the same control on a
              // page).
              builder: (context, t, body) => _SinkMask(
                shader: widget.glassUnderHeader || t == 0
                    ? null
                    : (rect) {
                        final h = rect.height <= 0 ? 1.0 : rect.height;
                        double at(double y) => (y / h).clamp(0.0, 1.0);
                        Color a(double v) =>
                            Colors.white.withValues(alpha: 1 - t * (1 - v));
                        // Isi tenggelam ke bawah kaca: makin ke atas makin
                        // samar (tidak hilang total), kurva smoothstep banyak
                        // titik agar tanpa pita, sampai 1,6x tinggi area header.
                        const to = 1.6, n = 12;
                        final ys = [for (var i = 0; i <= n; i++) to * i / n];
                        double ease(double y) {
                          final x = (y / to).clamp(0.0, 1.0);
                          return 0.35 + 0.65 * x * x * (3 - 2 * x);
                        }

                        return LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [for (final y in ys) a(ease(y))],
                          stops: [for (final y in ys) at(extent * y)],
                        ).createShader(rect);
                      },
                child: body,
              ),
            ),
          ),
        ),
        if (widget.glassUnderHeader)
          // Header berupa judul: kaca liquid di belakang judul tanpa garis
          // tepi, muncul saat isi di-scroll.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: extent,
            child: IgnorePointer(
              child: _TitleGlass(
                scrolled: _scrolled,
                dark: widget.dark,
                transparency: widget.transparency,
              ),
            ),
          )
        else ...[
          // Distorsi lensa di tepi bawah area header (sama seperti header
          // tetap & nav bar): isi yang di-scroll ke belakangnya melengkung
          // memanjang; muncul perlahan bersama kaca.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: extent,
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: _scrolled ? 1.0 : 0.0),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                // Lens at full strength as soon as content scrolls behind
                // (no fade-in), fades out with the glass.
                builder: (context, t, _) => GlassLensDistortion(
                  enabled: _scrolled || t > 0.01,
                  edges: _scrolled
                      ? LensEdges.bottomOnly
                      : LensEdges.bottomOnly * t,
                  depth: GlassBar.lensDepthFor(extent),
                  reach: 0,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          // Kaca buram di atas: selebar sheet (ikut sudut lengkungnya),
          // kekuatannya memudar halus ke bawah sehingga tidak ada pita atau
          // garis batas.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: extent * 1.6,
            child: IgnorePointer(
              child: _SinkGlass(scrolled: _scrolled, dark: widget.dark),
            ),
          ),
        ],
        Positioned(top: 0, left: 0, right: 0, child: header),
      ],
    );
  }
}

/// Kaca liquid di belakang judul [GlassSinkHeader] (glassUnderHeader), resep
/// yang sama dengan nav bar kaca: distorsi lensa di tepi bawah (isi yang
/// masuk ke belakang judul melengkung memanjang), blur ikut Transparansi
/// kaca, dan isi kaca sewarna tema ([GlassMaterial.themedFillOf]: terang =
/// putih, gelap = kehitaman). Rata dari tepi atas sampai batas bawah judul,
/// tanpa garis tepi/bayangan. Muncul perlahan saat isi di-scroll.
class _TitleGlass extends StatelessWidget {
  const _TitleGlass({
    required this.scrolled,
    required this.dark,
    this.transparency,
  });

  final bool scrolled;
  final bool dark;
  final ValueListenable<int?>? transparency;

  @override
  Widget build(BuildContext context) {
    final source = transparency;
    if (source == null) return _build(context, null);
    return ValueListenableBuilder<int?>(
      valueListenable: source,
      builder: (context, t, _) => _build(context, t),
    );
  }

  /// [percent]: Transparansi kaca yang dipakai (null = yang dipakai
  /// aplikasi).
  Widget _build(BuildContext context, int? percent) {
    final base = dark ? const Color(0xFF111827) : Colors.white;
    // Modal glass like the sheet it sits in: the overlay glass of the
    // Transparency, at most that of 96% (`GlassAppearance.modalFill`).
    final modal = percent == null
        ? null
        : GlassAppearance.modalTransparencyAt(percent);
    final fill = modal == null
        ? GlassMaterial.modalFill
        : GlassAppearance.overlayFillAt(modal);
    final blurScale = modal == null
        ? GlassMaterial.modalBlurScale
        : GlassAppearance.overlayBlurScaleAt(modal);
    return LayoutBuilder(
      builder: (context, box) => TweenAnimationBuilder<double>(
        tween: Tween(end: scrolled ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (context, t, _) {
          if (!scrolled && t < 0.01) return const SizedBox.expand();
          // Lens at full strength as soon as content scrolls behind the
          // title (no fade-in: text entering it bends right away); only
          // the glass fades in. It fades out with the glass.
          return GlassLensDistortion(
            enabled: true,
            edges: scrolled ? LensEdges.bottomOnly : LensEdges.bottomOnly * t,
            // As wide as the nav bar's band (0.42 × height), like fixed
            // headers.
            depth: GlassBar.lensDepthFor(box.maxHeight),
            reach: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: glassFilterOf(
                  context,
                  18 * t,
                  scale: blurScale,
                  saturate: false,
                ),
                child: ColoredBox(
                  color: base.withValues(alpha: fill * t),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Kaca buram di bagian atas saat isi di-scroll ke belakangnya: blur + isi
/// kaca tipis, ditutup gradasi (ShaderMask) yang penuh di atas lalu memudar
/// halus ke bawah. Hasilnya isi tampak tenggelam ke bawah kaca, bukan
/// terpotong oleh kotak atau pita blur.
class _SinkGlass extends StatelessWidget {
  const _SinkGlass({required this.scrolled, required this.dark});

  final bool scrolled;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: scrolled ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      builder: (context, t, _) {
        if (t < 0.01) return const SizedBox.expand();
        const n = 20;
        double ease(double x) => 1 - x * x * (3 - 2 * x);
        return ClipRect(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                for (var i = 0; i <= n; i++)
                  Colors.white.withValues(
                    alpha: t * ease((i / n - 0.35).clamp(0.0, 0.65) / 0.65),
                  ),
              ],
              stops: [for (var i = 0; i <= n; i++) i / n],
            ).createShader(rect),
            child: BackdropFilter(
              filter: glassFilterOf(
                context,
                14,
                scale: GlassMaterial.modalBlurScale,
                saturate: false,
              ),
              child: ColoredBox(
                color: (dark ? GlassColors.darkCard : Colors.white).withValues(
                  alpha: GlassMaterial.modalFill,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Melaporkan ukuran [child] setelah layout (untuk mengukur header).
class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this.onSize, required super.child});

  final ValueChanged<Size> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(onSize);

  @override
  void updateRenderObject(BuildContext context, _RenderSizeReporter r) =>
      r.onSize = onSize;
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onSize);

  ValueChanged<Size> onSize;
  Size? _last;

  @override
  void performLayout() {
    super.performLayout();
    if (size == _last) return;
    _last = size;
    final s = size;
    WidgetsBinding.instance.addPostFrameCallback((_) => onSize(s));
  }
}

/// [ShaderMask] (`dstIn`) that pushes its layer only while [shader] is set,
/// so the widget tree stays the same when the mask turns on and off.
class _SinkMask extends SingleChildRenderObjectWidget {
  const _SinkMask({required this.shader, super.child});

  /// Null: no mask (the child paints straight into its parent).
  final ShaderCallback? shader;

  @override
  _RenderSinkMask createRenderObject(BuildContext context) =>
      _RenderSinkMask(shader);

  @override
  void updateRenderObject(BuildContext context, _RenderSinkMask renderObject) {
    renderObject.shader = shader;
  }
}

class _RenderSinkMask extends RenderProxyBox {
  _RenderSinkMask(this._shader);

  ShaderCallback? _shader;
  set shader(ShaderCallback? v) {
    if ((v == null) != (_shader == null)) markNeedsCompositingBitsUpdate();
    _shader = v;
    markNeedsPaint();
  }

  final _layer = LayerHandle<ShaderMaskLayer>();

  @override
  bool get alwaysNeedsCompositing => child != null && _shader != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    final shader = _shader;
    if (child == null || shader == null) {
      _layer.layer = null;
      super.paint(context, offset);
      return;
    }
    final layer = _layer.layer ??= ShaderMaskLayer();
    layer
      ..shader = shader(Offset.zero & size)
      ..maskRect = offset & size
      ..blendMode = BlendMode.dstIn;
    context.pushLayer(layer, super.paint, offset);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}
