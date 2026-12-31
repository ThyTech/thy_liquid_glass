import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

/// Kaca sewarna tema (tab bar bawah, kaca peta): ikut Transparansi kaca.
/// 100% = bening di tema terang, sedikit gelap di tema gelap.
void main() {
  final saved = GlassMaterial.fill;
  tearDown(() => GlassMaterial.fill = saved);

  double themedAt(int transparency, {required bool dark}) {
    GlassMaterial.fill = GlassAppearance(transparency: transparency).glassFill;
    return GlassMaterial.themedFillOf(dark: dark);
  }

  test('terang: 90% → paling pekat, 100% → bening', () {
    expect(
      themedAt(90, dark: false),
      closeTo(GlassMaterial.themedFillMax, 1e-9),
    );
    expect(themedAt(95, dark: false), closeTo(0.30, 1e-9));
    expect(themedAt(100, dark: false), 0);
  });

  test('gelap: 100% tetap sedikit gelap', () {
    expect(
      themedAt(90, dark: true),
      closeTo(GlassMaterial.themedFillMax, 1e-9),
    );
    expect(themedAt(95, dark: true), closeTo(0.425, 1e-9));
    expect(
      themedAt(100, dark: true),
      closeTo(GlassMaterial.themedFillDarkMin, 1e-9),
    );
  });

  test('themedFillFor (nilai slider pratinjau) = themedFillOf nilai itu', () {
    for (final dark in [false, true]) {
      for (var t = 90; t <= 100; t++) {
        expect(
          GlassMaterial.themedFillFor(
            fill: GlassAppearance.fillAt(t),
            dark: dark,
          ),
          closeTo(themedAt(t, dark: dark), 1e-9),
        );
      }
    }
  });

  test('makin transparan → makin bening, tiap persen, kedua tema', () {
    for (final dark in [false, true]) {
      for (var t = 90; t < 100; t++) {
        expect(themedAt(t + 1, dark: dark), lessThan(themedAt(t, dark: dark)));
      }
    }
  });
}
