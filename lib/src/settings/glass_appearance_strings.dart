import 'package:flutter/widgets.dart';

/// Texts of [GlassAppearanceSheet]. Indonesian and English are built in;
/// [of] picks one from the app locale (English for other languages). Pass
/// your own instance to the sheet for other languages.
@immutable
class GlassAppearanceStrings {
  const GlassAppearanceStrings({
    required this.title,
    required this.style,
    required this.glass,
    required this.standard,
    required this.styleLowEndHint,
    required this.transparency,
    required this.transparencyHint,
    required this.transparencyScale,
    required this.transparencyPreview,
    required this.transparencyCurrent,
    required this.apply,
    required this.cancel,
    required this.blur,
    required this.blurAuto,
    required this.blurOn,
    required this.blurOff,
    required this.blurHint,
    required this.blurAutoOn,
    required this.blurAutoOff,
    this.close = 'Close',
  });

  final String title;
  final String style;
  final String glass;
  final String standard;
  final String styleLowEndHint;
  final String transparency;
  final String transparencyHint;
  final String transparencyScale;
  final String transparencyPreview;

  /// Shows the Transparency in use, e.g. "In use: 95%".
  final String Function(int percent) transparencyCurrent;
  final String apply;
  final String cancel;
  final String blur;
  final String blurAuto;
  final String blurOn;
  final String blurOff;
  final String blurHint;
  final String blurAutoOn;
  final String blurAutoOff;

  /// Label of the sheet's close button.
  final String close;

  static GlassAppearanceStrings of(BuildContext context) =>
      Localizations.maybeLocaleOf(context)?.languageCode == 'id' ? id : en;

  static final id = GlassAppearanceStrings(
    title: 'Tampilan',
    style: 'Gaya tampilan',
    glass: 'Liquid Glass',
    standard: 'Standar',
    styleLowEndHint:
        'HP ini otomatis memakai tampilan Standar agar tetap '
        'lancar. Anda tetap bisa memilih Liquid Glass.',
    transparency: 'Transparansi kaca',
    transparencyHint:
        'Geser untuk melihat pratinjau, lalu ketuk Terapkan '
        'untuk memakainya di seluruh aplikasi. Makin ke kanan kaca makin '
        'bening (isi & blur makin tipis), ke kiri teks lebih mudah dibaca.',
    transparencyScale:
        '90% = teks paling jelas · 95% = bawaan · 100% = hanya tepi kaca',
    transparencyPreview: 'Pratinjau',
    transparencyCurrent: (p) => 'Dipakai sekarang: $p%',
    apply: 'Terapkan',
    cancel: 'Batal',
    close: 'Tutup',
    blur: 'Efek blur',
    blurAuto: 'Otomatis',
    blurOn: 'Nyala',
    blurOff: 'Mati',
    blurHint:
        'Blur dipakai di kaca yang dilewati isi di belakangnya '
        '(bilah navigasi, judul tetap, dan sheet).',
    blurAutoOn: 'HP ini: blur otomatis nyala.',
    blurAutoOff: 'HP ini: blur otomatis mati agar aplikasi tetap lancar.',
  );

  static final en = GlassAppearanceStrings(
    title: 'Appearance',
    style: 'Display style',
    glass: 'Liquid Glass',
    standard: 'Standard',
    styleLowEndHint:
        'This device uses the Standard look automatically so it '
        'stays smooth. You can still choose Liquid Glass.',
    transparency: 'Glass transparency',
    transparencyHint:
        'Slide to preview, then tap Apply to use it across the '
        'app. Further right is clearer glass (thinner tint and blur), '
        'further left is easier-to-read text.',
    transparencyScale:
        '90% = clearest text · 95% = default · 100% = only the glass edges',
    transparencyPreview: 'Preview',
    transparencyCurrent: (p) => 'In use: $p%',
    apply: 'Apply',
    cancel: 'Cancel',
    close: 'Close',
    blur: 'Blur effect',
    blurAuto: 'Auto',
    blurOn: 'On',
    blurOff: 'Off',
    blurHint:
        'Blur is used on glass with content moving behind it '
        '(navigation bar, fixed headers and sheets).',
    blurAutoOn: 'This device: blur is on automatically.',
    blurAutoOff:
        'This device: blur is off automatically so the app stays '
        'smooth.',
  );
}
