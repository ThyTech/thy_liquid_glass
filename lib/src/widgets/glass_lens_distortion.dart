import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'liquid_glass.dart';

/// Shader distorsi lensa (`shaders/glass_lens.frag`); hanya Impeller.
/// Dimuat sekali; widget yang memakainya ikut dibangun ulang saat siap.
abstract final class GlassLensShader {
  static final ValueNotifier<ui.FragmentProgram?> program = ValueNotifier(null);
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= () async {
    if (!ui.ImageFilter.isShaderFilterSupported) return;
    try {
      program.value = await ui.FragmentProgram.fromAsset(
        'packages/thy_liquid_glass/shaders/glass_lens.frag',
      );
    } catch (error, stack) {
      // Tanpa shader: kaca tetap seperti biasa, galat tetap dilaporkan.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'thy_liquid_glass',
          context: ErrorDescription('loading the glass lens shader'),
        ),
      );
    }
  }();
}

/// Tepi kaca yang membiaskan isi di belakangnya.
class LensEdges {
  const LensEdges({
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
    this.left = 0,
  });

  static const all = LensEdges(top: 1, right: 1, bottom: 1, left: 1);

  /// Header / bar tetap di atas: isi masuk dari bawah.
  static const bottomOnly = LensEdges(bottom: 1);

  /// Tepi atas area scroll (mis. di dalam bottom sheet): isi keluar ke atas.
  static const topOnly = LensEdges(top: 1);

  final double top, right, bottom, left;

  LensEdges operator *(double s) => LensEdges(
    top: top * s,
    right: right * s,
    bottom: bottom * s,
    left: left * s,
  );

  @override
  bool operator ==(Object other) =>
      other is LensEdges &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom &&
      other.left == left;

  @override
  int get hashCode => Object.hash(top, right, bottom, left);
}

/// Distorsi lensa di belakang kaca [child]: isi yang di-scroll di belakang
/// kaca tampak melengkung & memanjang di [edges] (tepi kaca tebal), tengah
/// apa adanya. Kaca [child] (blur sesuai Transparansi kaca) tetap digambar
/// di atasnya. Hanya di Liquid Glass dengan blur nyala dan Impeller; selain
/// itu [child] apa adanya.
class GlassLensDistortion extends StatelessWidget {
  const GlassLensDistortion({
    super.key,
    required this.child,
    this.radius = 0,
    this.edges = LensEdges.all,
    this.depth = 24,
    this.enabled = true,
    this.reach = 4,
    this.magnify = 1,
  });

  final Widget child;

  /// Radius sudut kaca (dp).
  final double radius;

  /// Bobot tiap tepi (0–1); dipakai juga untuk memudarkan efek.
  final LensEdges edges;

  /// Lebar tepi yang membias (dp).
  final double depth;
  final bool enabled;

  /// Lapisan lensa sedikit lebih lebar dari kaca (dp), di luar potongan
  /// kaca, agar tepinya tergambar utuh. 0 bila lapisan berada di dalam
  /// potongan lain (mis. bottom sheet) agar tidak terpotong.
  final double reach;

  /// Magnifies what is under the glass from its center (1 = as is, the
  /// default), e.g. a lens drawn on top of a label ([GlassKnob.overContent]).
  final double magnify;

  /// Ubah ke true untuk menandai area kaca merah (cek koordinat shader).
  static const bool _debug = false;

  /// Shader siap dan bahan kaca memakai blur.
  /// Tepi sheet yang naik dari bawah layar: atas + kiri + kanan (tepi
  /// bawahnya di luar layar).
  static const LensEdges sheetEdges = LensEdges(top: 1, right: 1, left: 1);

  static bool availableFor({required bool blur}) =>
      blur && !GlassMaterial.solid && GlassLensShader.program.value != null;

  @override
  Widget build(BuildContext context) {
    // iOS di atas peta native: shader tidak bisa membaca peta (kotak gelap).
    if (NativeViewBackdrop.limited(context)) return child;
    GlassLensShader.load();
    return ValueListenableBuilder<ui.FragmentProgram?>(
      valueListenable: GlassLensShader.program,
      child: child,
      builder: (context, program, child) {
        final off = edges.top + edges.right + edges.bottom + edges.left <= 0;
        if (!enabled || program == null || GlassMaterial.solid || off) {
          return child!;
        }
        // passthrough: ukuran isi persis sama seperti tanpa lensa (mis.
        // tombol lebar penuh tidak menyusut).
        return Stack(
          clipBehavior: Clip.none,
          fit: StackFit.passthrough,
          children: [
            Positioned(
              left: -reach,
              top: -reach,
              right: -reach,
              bottom: -reach,
              child: _LensLayer(
                program: program,
                dpr: MediaQuery.devicePixelRatioOf(context),
                radius: radius,
                edges: edges,
                depth: depth,
                reach: reach,
                magnify: magnify,
              ),
            ),
            child!,
          ],
        );
      },
    );
  }
}

class _LensLayer extends LeafRenderObjectWidget {
  const _LensLayer({
    required this.program,
    required this.dpr,
    required this.radius,
    required this.edges,
    required this.depth,
    required this.reach,
    required this.magnify,
  });

  final ui.FragmentProgram program;
  final double dpr, radius, depth, reach, magnify;
  final LensEdges edges;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLensLayer(
    program.fragmentShader(),
    dpr: dpr,
    screen: View.of(context).physicalSize,
    radius: radius,
    edges: edges,
    edgeDepth: depth,
    reach: reach,
    magnify: magnify,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderLensLayer r) => r
    ..dpr = dpr
    ..screen = View.of(context).physicalSize
    ..radius = radius
    ..edges = edges
    ..edgeDepth = depth
    ..reach = reach
    ..magnify = magnify;
}

class _RenderLensLayer extends RenderBox {
  _RenderLensLayer(
    this._shader, {
    required double dpr,
    required Size screen,
    required double radius,
    required LensEdges edges,
    required double edgeDepth,
    required double reach,
    required double magnify,
  }) : _reach = reach,
       _magnify = magnify,
       _dpr = dpr,
       _screen = screen,
       _radius = radius,
       _edges = edges,
       _edgeDepth = edgeDepth;

  final ui.FragmentShader _shader;
  final _clip = LayerHandle<ClipRRectLayer>();

  double _reach;
  set reach(double v) {
    if (v == _reach) return;
    _reach = v;
    markNeedsPaint();
  }

  double _magnify;
  set magnify(double v) {
    if (v == _magnify) return;
    _magnify = v;
    markNeedsPaint();
  }

  double _dpr;
  set dpr(double v) {
    if (v == _dpr) return;
    _dpr = v;
    markNeedsPaint();
  }

  Size _screen;
  set screen(Size v) {
    if (v == _screen) return;
    _screen = v;
    markNeedsPaint();
  }

  double _radius;
  set radius(double v) {
    if (v == _radius) return;
    _radius = v;
    markNeedsPaint();
  }

  LensEdges _edges;
  set edges(LensEdges v) {
    if (v == _edges) return;
    _edges = v;
    markNeedsPaint();
  }

  double _edgeDepth;
  set edgeDepth(double v) {
    if (v == _edgeDepth) return;
    _edgeDepth = v;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool get alwaysNeedsCompositing => true;

  /// Kotak layar (logis) saat terakhir digambar; dipakai shader.
  Rect? _paintedAt;

  Rect _screenRect() =>
      MatrixUtils.transformRect(getTransformTo(null), Offset.zero & size);
  bool _watching = false;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _watchPosition();
  }

  /// Posisi kaca di layar dimasukkan ke shader saat paint. Bila kaca
  /// berpindah tanpa digambar ulang (mis. Beranda masuk dengan animasi
  /// transisi saat aplikasi pertama dibuka, di balik RepaintBoundary nav
  /// bar), lensa membias di tempat yang salah sehingga tak terlihat sampai
  /// ada yang memicu gambar ulang (ketuk / kembali ke aplikasi). Maka setiap
  /// frame posisi dicek; bila bergeser, gambar ulang. Tanpa frame baru tidak
  /// ada biaya (callback hanya jalan setelah frame).
  void _watchPosition() {
    if (_watching) return;
    _watching = true;
    SchedulerBinding.instance.addPostFrameCallback(_checkPosition);
  }

  void _checkPosition(Duration _) {
    _watching = false;
    if (!attached) return;
    final painted = _paintedAt;
    if (painted != null && hasSize && !debugNeedsPaint) {
      // Moved or scaled (e.g. a glass button growing while held).
      final now = _screenRect();
      if ((now.topLeft - painted.topLeft).distanceSquared > 0.01 ||
          (now.width - painted.width).abs() > 0.1 ||
          (now.height - painted.height).abs() > 0.1) {
        markNeedsPaint();
      }
    }
    _watchPosition();
  }

  @override
  void dispose() {
    _clip.layer = null;
    _shader.dispose();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // Koordinat shader: piksel layar (lihat `origin` di shader). Ukuran di
    // layar, bukan ukuran tata letak: kaca yang diperbesar (Transform, mis.
    // tombol yang ditahan) tetap membias tepat di tepinya.
    final screen = _screenRect();
    _paintedAt = screen;
    final k = size.width > 0 ? screen.width / size.width : 1.0;
    final global = screen.topLeft;
    final region = global * _dpr;
    final m = _reach * _dpr * k;
    final w = screen.width * _dpr - m * 2, h = screen.height * _dpr - m * 2;
    var i = 0;
    void f(double v) => _shader.setFloat(i++, v);
    f(0); // u_size (diisi engine)
    f(0);
    f(region.dx + m); // u_rect: kaca
    f(region.dy + m);
    f(w);
    f(h);
    f(region.dx); // u_region
    f(region.dy);
    f(_screen.width); // u_screen
    f(_screen.height);
    f(_radius * _dpr * k); // u_radius
    f(_edgeDepth * _dpr * k); // u_edge
    f(0.6); // u_bend: tepi menampilkan isi 0,6 × u_edge di luarnya
    f(_edges.top); // u_edges
    f(_edges.right);
    f(_edges.bottom);
    f(_edges.left);
    f(GlassLensDistortion._debug ? 1 : 0); // u_debug
    // u_frame: pojok GlassLensFrame terdekat (lapisan induk yang di iOS
    // menjadi tekstur latar lensa di dalamnya), atau area lapisan sendiri.
    RenderObject? p = parent;
    while (p != null && p is! _RenderLensFrame) {
      p = p.parent;
    }
    final frame = p is _RenderLensFrame && p.attached
        ? p.localToGlobal(Offset.zero) * _dpr
        : region;
    f(frame.dx);
    f(frame.dy);
    f(_magnify); // u_zoom
    final filter = ui.ImageFilter.shader(_shader);
    // Magnified (a lens over a label): the result replaces what is under
    // it. Blended over it instead, a translucent layer (e.g. inside a
    // glass sheet) would still show the label at its own size: doubled.
    final blend = _magnify > 1 ? BlendMode.src : BlendMode.srcOver;
    final l = layer as BackdropFilterLayer?;
    if (l == null) {
      layer = BackdropFilterLayer(filter: filter, blendMode: blend);
    } else {
      l
        ..filter = filter
        ..blendMode = blend;
    }
    // Clipped to the glass shape (the rounded rect the shader bends), not
    // to the layer's box: outside the glass the shader only passes the
    // backdrop through, and inside a glass sheet that backdrop texture is
    // not exactly what shows there, so the box's corners around a pill
    // showed as a darker square (e.g. the segmented thumb in a sheet).
    final glass = (Offset.zero & size).deflate(_reach);
    _clip.layer = context.pushClipRRect(
      true,
      offset,
      Offset.zero & size,
      RRect.fromRectAndRadius(
        glass,
        Radius.circular(math.min(_radius, glass.shortestSide / 2)),
      ),
      (ctx, o) => ctx.pushLayer(layer!, (_, _) {}, o),
      oldLayer: _clip.layer,
    );
  }
}

/// Penanda bingkai lapisan yang membungkus [GlassLensDistortion] di
/// dalamnya, mis. isi bottom sheet berblur ([GlassSheetSurface]). Di Impeller
/// Metal (iOS) tekstur latar lensa di dalam lapisan seperti itu seluas
/// lapisan induk dengan koordinat dari pojoknya; tanpa penanda ini lensa di
/// dalam sheet (bilah kaca judul, kartu pratinjau) meleset dan tidak tampak.
class GlassLensFrame extends SingleChildRenderObjectWidget {
  const GlassLensFrame({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLensFrame();
}

class _RenderLensFrame extends RenderProxyBox {}
