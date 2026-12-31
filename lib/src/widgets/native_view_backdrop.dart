import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Menandai layar yang memuat tampilan native (peta MapLibre) di belakang
/// kaca, mis. peta penuh, Pilih Lokasi, dan layar dengan peta kecil.
///
/// Di iOS peta adalah platform view (UIKit): Flutter tidak bisa membaca
/// pikselnya untuk efek kaca. Distorsi lensa (shader) di atasnya tampil
/// sebagai kotak gelap, dan blur hanya berjalan bila filternya blur murni
/// (blur + saturasi gabungan diabaikan, kaca jadi tidak buram). Maka di
/// dalam penanda ini, khusus iOS: tanpa lensa ([GlassLensDistortion]) dan
/// blur murni ([glassFilterOf]). Android menggambar peta sebagai tekstur
/// Flutter sehingga tidak terpengaruh.
///
/// Modal sheet & dialog yang dibuka dari layar bertanda ikut bertanda
/// ([showAppModalBottomSheet], [showAppDialog]), karena tampil di atas peta
/// yang sama.
class NativeViewBackdrop extends InheritedWidget {
  const NativeViewBackdrop({super.key, required super.child});

  /// Ada penanda di atas [context] (di platform apa pun).
  static bool present(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NativeViewBackdrop>() != null;

  /// Efek kaca di [context] dibatasi: iOS dan di atas tampilan native.
  static bool limited(BuildContext context) =>
      defaultTargetPlatform == TargetPlatform.iOS && present(context);

  @override
  bool updateShouldNotify(NativeViewBackdrop oldWidget) => false;
}
