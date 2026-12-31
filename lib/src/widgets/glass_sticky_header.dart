// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../appearance/glass_appearance.dart';
import 'glass_lens_distortion.dart';
import 'liquid_glass.dart';

/// Header tetap (judul, tab, pencarian, filter) di atas isi yang di-scroll.
///
/// Liquid Glass dengan blur nyala: header melayang di atas isi sebagai kaca
/// (blur + isi sesuai Pengaturan > Tampilan > Transparansi kaca), sehingga
/// isi yang di-scroll lewat di belakang header dan tetap terlihat samar,
/// bukan terpotong lurus di bawahnya. [builder] menerima tinggi header
/// (`topInset`) untuk ditambahkan ke jarak atas daftar dan `edgeOffset`
/// RefreshIndicator.
///
/// Tanpa blur / Standar: header di atas isi seperti biasa (`topInset` 0).
class GlassStickyHeader extends StatefulWidget {
  const GlassStickyHeader({
    super.key,
    required this.header,
    required this.builder,
  });

  final Widget header;
  final Widget Function(BuildContext context, double topInset) builder;

  @override
  State<GlassStickyHeader> createState() => _GlassStickyHeaderState();
}

class _GlassStickyHeaderState extends State<GlassStickyHeader> {
  double? _height;
  bool _scrolled = false;

  bool _onScroll(Notification n) {
    final scrolled = scrolledUnderFrom(n);
    if (scrolled != null && scrolled != _scrolled && mounted) {
      setState(() => _scrolled = scrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (!glassOverlayOn(context)) {
      return Column(
        children: [
          widget.header,
          Expanded(child: Builder(builder: (c) => widget.builder(c, 0))),
        ],
      );
    }
    final h = _height;
    return Stack(
      children: [
        Positioned.fill(
          // Satu frame pertama disembunyikan sampai tinggi header terukur,
          // agar isi tidak melompat.
          child: Opacity(
            opacity: h == null ? 0 : 1,
            child: NotificationListener<Notification>(
              onNotification: _onScroll,
              child: Builder(builder: (c) => widget.builder(c, h ?? 0)),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _SizeReporter(
            onHeight: (value) {
              if (value != _height && mounted) {
                setState(() => _height = value);
              }
            },
            child: GlassBar(
              scrolled: _scrolled,
              lensDepth: GlassBar.lensDepthFor(h ?? 0),
              child: widget.header,
            ),
          ),
        ),
      ],
    );
  }
}

/// Melaporkan tinggi anaknya setiap kali berubah (setelah layout).
class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSizeReporter renderObject,
  ) => renderObject.onHeight = onHeight;
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height != _last) {
      _last = height;
      WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
    }
  }
}

/// True bila kaca melayang dipakai: Liquid Glass dengan blur nyala. Tanpa
/// blur / Standar, header & AppBar tetap seperti biasa (isi tidak lewat di
/// belakangnya).
bool glassOverlayOn(BuildContext context) =>
    GlassDecor.isGlass(context) && GlassAppearanceScope.of(context).blurOn;

/// `clipBehavior` untuk daftar utama halaman ber-AppBar: kaca = tidak
/// dipotong di tepi atas, sehingga isi yang di-scroll ke atas tergambar di
/// belakang AppBar kaca ([GlassBarBackground]) dan tetap terlihat samar.
///
/// Cukup untuk SingleChildScrollView (satu anak yang menembus tepi atas).
/// ListView hanya menggambar item yang masih menyentuh area tampilnya, jadi
/// halaman ber-ListView memakai [glassAppBarInset].
Clip glassScrollClip(BuildContext context) =>
    glassOverlayOn(context) ? Clip.none : Clip.hardEdge;

/// Halaman ber-AppBar dengan ListView: pasang
/// `extendBodyBehindAppBar: glassOverlayOn(context)` dan tambahkan nilai ini
/// ke padding atas daftar (serta isi lain di body). Daftar lalu mengisi
/// sampai ke belakang AppBar kaca, jadi item yang sudah lewat tetap
/// tergambar samar di baliknya. 0 bila kaca melayang mati.
///
/// Panggil dengan context halaman (di luar Scaffold).
double glassAppBarInset(BuildContext pageContext) => glassOverlayOn(pageContext)
    ? MediaQuery.paddingOf(pageContext).top + kToolbarHeight
    : 0;

/// Dari notifikasi scroll daftar utama (kedalaman 0, vertikal): true bila
/// ada isi yang sudah lewat ke atas (di belakang bar), false bila di posisi
/// paling atas, null bila notifikasi tidak relevan.
bool? scrolledUnderFrom(Notification n) {
  final ScrollMetrics metrics;
  if (n is ScrollNotification && n.depth == 0) {
    metrics = n.metrics;
  } else if (n is ScrollMetricsNotification && n.depth == 0) {
    metrics = n.metrics;
  } else {
    return null;
  }
  if (metrics.axis != Axis.vertical) return null;
  return metrics.axisDirection == AxisDirection.up
      ? metrics.extentAfter > 0.5
      : metrics.extentBefore > 0.5;
}

/// Lapisan kaca di belakang [child] bila [glassOverlayOn]; selain itu [child]
/// apa adanya.
///
/// Seperti bilah navigasi kaca: kaca (blur + isi sesuai Transparansi kaca +
/// tepi bawah berkilau dan bayangan tipis) baru muncul perlahan saat ada isi
/// yang di-scroll ke belakangnya ([scrolled]). Di posisi paling atas bar
/// bening tanpa blur, jadi tidak ada pita buram di kiri-kanan isi.
/// Susunan widget tetap sama di kedua keadaan (blur hanya dinyalakan/
/// dimatikan), agar isi bar (mis. kolom pencarian) tidak kehilangan state.
///
/// Distorsi lensa di tepi bawah ([GlassLensDistortion]): isi yang di-scroll
/// ke atas, masuk ke belakang bar, tampak melengkung memanjang di tepi
/// bawahnya seperti di nav bar; ikut muncul perlahan bersama kaca.
class GlassBar extends StatelessWidget {
  const GlassBar({
    super.key,
    required this.child,
    this.scrolled = true,
    this.frosted = true,
    this.edge = true,
    this.fill,
    this.blurScale,
    this.lensDepth,
  });

  final Widget child;
  final bool scrolled;

  /// false = tanpa blur: isi di belakang tetap jelas, hanya melengkung di
  /// tepi bawah (lensa), mis. AppBar di atas peta.
  final bool frosted;

  /// false = tanpa garis berkilau + bayangan di tepi bawah: tepi bar hanya
  /// lensa (distorsi penuh), mis. AppBar di atas peta.
  final bool edge;

  /// Kepekatan isi kaca pengganti [GlassMaterial.barFill], mis.
  /// [GlassMaterial.themedFillOf] untuk AppBar di atas peta (sewarna tema,
  /// peta terang tidak membuat bar tampak terang di tema gelap).
  final double? fill;

  /// Blur multiplier replacing [GlassMaterial.barBlurScale], e.g.
  /// [GlassMaterial.modalBlurScale] for a bar inside a modal sheet.
  final double? blurScale;

  /// Width of the refracting band along the bottom edge (dp). Null: like
  /// the nav bar's lens, [lensDepthFor] the bar's height when the bar is
  /// given a height (e.g. an AppBar background), else 24.
  final double? lensDepth;

  /// Refracting band of a bar [height] dp tall, as wide as the nav bar's
  /// (0.42 × its height) so content entering it bends as visibly, between
  /// 24 and 48 dp so a tall header does not bend what is behind its title.
  static double lensDepthFor(double height) =>
      (height * 0.42).clamp(24.0, 48.0);

  @override
  Widget build(BuildContext context) {
    if (!glassOverlayOn(context)) return child;
    if (lensDepth == null) {
      return LayoutBuilder(
        builder: (context, c) =>
            _bar(context, c.hasBoundedHeight ? lensDepthFor(c.maxHeight) : 24),
      );
    }
    return _bar(context, lensDepth!);
  }

  Widget _bar(BuildContext context, double depth) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? const Color(0xFF111827) : Colors.white;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: scrolled ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: child,
      builder: (context, t, child) => GlassLensDistortion(
        // The lens is on at full strength as soon as content scrolls
        // behind the bar (no fade-in: text entering it bends right away);
        // only the glass fades in. It fades out with the glass.
        enabled: scrolled || t > 0.01,
        edges: scrolled ? LensEdges.bottomOnly : LensEdges.bottomOnly * t,
        depth: depth,
        child: CustomPaint(
          foregroundPainter: edge ? _BarEdgePainter(t: t, dark: dark) : null,
          child: ClipRect(
            child: BackdropFilter(
              enabled: frosted && t > 0.01,
              // Kaca di atas isi yang bergerak (GlassMaterial.barFill /
              // barBlurScale): ikut Transparansi, blur minimal tipis.
              filter: glassFilterOf(
                context,
                12 * t.clamp(0.01, 1.0),
                scale: blurScale ?? GlassMaterial.barBlurScale,
                saturate: false,
              ),
              child: ColoredBox(
                color: base.withValues(
                  alpha: (fill ?? GlassMaterial.barFill) * t,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tepi bawah bar kaca saat isi lewat di belakangnya: garis berkilau tipis
/// + bayangan lembut di bawahnya (seperti tepi bilah navigasi kaca).
class _BarEdgePainter extends CustomPainter {
  const _BarEdgePainter({required this.t, required this.dark});

  final double t;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0.01) return;
    final y = size.height;
    canvas.drawRect(
      Rect.fromLTWH(0, y, size.width, 8),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: (dark ? 0.22 : 0.06) * t),
            Colors.black.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, y, size.width, 8)),
    );
    canvas.drawLine(
      Offset(0, y - 0.5),
      Offset(size.width, y - 0.5),
      Paint()
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: (dark ? 0.18 : 0.85) * t),
    );
  }

  @override
  bool shouldRepaint(_BarEdgePainter old) => old.t != t || old.dark != dark;
}

/// Latar AppBar kaca: pasang sebagai `flexibleSpace` AppBar, bersama
/// [glassScrollClip] pada daftar utama halaman. Kaca baru muncul saat isi
/// halaman di-scroll ke belakang AppBar (lewat ScrollNotificationObserver
/// milik Scaffold, sama seperti AppBar mendeteksi "scrolled under").
class GlassBarBackground extends StatefulWidget {
  const GlassBarBackground({super.key});

  @override
  State<GlassBarBackground> createState() => _GlassBarBackgroundState();
}

class _GlassBarBackgroundState extends State<GlassBarBackground> {
  ScrollNotificationObserverState? _observer;
  bool _scrolled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_onScroll);
    _observer = ScrollNotificationObserver.maybeOf(context);
    _observer?.addListener(_onScroll);
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll(ScrollNotification n) {
    final scrolled = scrolledUnderFrom(n);
    if (scrolled != null && scrolled != _scrolled && mounted) {
      setState(() => _scrolled = scrolled);
    }
  }

  @override
  Widget build(BuildContext context) =>
      GlassBar(scrolled: _scrolled, child: const SizedBox.expand());
}

/// Header yang menempel di atas dalam `CustomScrollView` (mis. baris judul
/// + filter di bawah kartu ringkasan): ikut ter-scroll sampai mencapai atas,
/// lalu menempel. Kaca: [GlassBar] yang muncul saat isi lewat di
/// belakangnya, sama seperti header Persetujuan. Standar: latar [solidColor]
/// padat.
class GlassPinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  GlassPinnedHeaderDelegate({
    required this.height,
    required this.child,
    required this.solidColor,
  });

  final double height;
  final Widget child;
  final Color solidColor;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final content = SizedBox(height: height, child: child);
    if (!glassOverlayOn(context)) {
      return ColoredBox(color: solidColor, child: content);
    }
    return GlassBar(
      scrolled: overlapsContent,
      lensDepth: GlassBar.lensDepthFor(height),
      child: content,
    );
  }

  @override
  bool shouldRebuild(GlassPinnedHeaderDelegate oldDelegate) =>
      oldDelegate.height != height ||
      oldDelegate.child != child ||
      oldDelegate.solidColor != solidColor;
}
