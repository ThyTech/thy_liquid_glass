// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() => GlassDevice.isLowEnd = false);

  group('GlassAppearance', () {
    test('fill and blur follow Transparency', () {
      expect(GlassAppearance.fillAt(95), closeTo(0.05, 1e-9));
      expect(GlassAppearance.blurScaleAt(90), 1);
      expect(GlassAppearance.blurScaleAt(95), closeTo(0.6, 1e-9));
      expect(GlassAppearance.blurScaleAt(100), 0);
      for (var t = 90; t < 100; t++) {
        expect(
          GlassAppearance.blurScaleAt(t + 1),
          lessThan(GlassAppearance.blurScaleAt(t)),
        );
      }
    });

    test('glass over moving content follows Transparency', () {
      const clear = GlassAppearance(transparency: 100);
      // Clear like cards, but tinted in the theme's color.
      expect(clear.stickyFill, GlassAppearance.overlayFillFloor);
      expect(clear.stickyBlurScale, GlassAppearance.overlayBlurFloor);
      const standard = GlassAppearance(transparency: 95);
      expect(standard.stickyFill, closeTo(0.25, 1e-9));
      const solidest = GlassAppearance(transparency: 90);
      expect(solidest.stickyFill, closeTo(0.30, 1e-9));
      expect(standard.stickyBlurScale, closeTo(0.6, 1e-9));
      for (var t = 90; t < 100; t++) {
        expect(
          GlassAppearance.overlayBlurScaleAt(t + 1),
          lessThanOrEqualTo(GlassAppearance.overlayBlurScaleAt(t)),
        );
      }
    });

    test('modal glass follows Transparency up to 96% and stays there', () {
      for (final t in [96, 97, 98, 99, 100]) {
        final a = GlassAppearance(transparency: t);
        expect(a.modalFill, closeTo(0.24, 1e-9));
        expect(a.modalBlurScale, GlassAppearance.blurScaleAt(96));
      }
      const solidest = GlassAppearance(transparency: 90);
      expect(solidest.modalFill, closeTo(0.30, 1e-9));
      expect(solidest.modalBlurScale, closeTo(1, 1e-9));
      // At 100% fixed headers and bars stay clearer than modals.
      const clear = GlassAppearance(transparency: 100);
      expect(clear.modalBlurScale, greaterThan(clear.stickyBlurScale));
    });

    test('blur: auto is off on low-end devices, never in Standard', () {
      expect(const GlassAppearance().blurOn, isTrue);
      GlassDevice.isLowEnd = true;
      expect(const GlassAppearance().blurOn, isFalse);
      expect(const GlassAppearance(blur: GlassBlur.on).blurOn, isTrue);
      expect(
        const GlassAppearance(
          look: GlassLook.standard,
          blur: GlassBlur.on,
        ).blurOn,
        isFalse,
      );
    });
  });

  group('GlassAppearanceController', () {
    test('load without saved choice: glass, or standard on low-end', () async {
      SharedPreferences.setMockInitialValues({});
      expect(
        (await GlassAppearanceController.load()).value,
        const GlassAppearance(),
      );
      GlassDevice.isLowEnd = true;
      expect(
        (await GlassAppearanceController.load()).value.look,
        GlassLook.standard,
      );
    });

    test('changes are saved and loaded back (clamped)', () async {
      SharedPreferences.setMockInitialValues({});
      final c = await GlassAppearanceController.load(keyPrefix: 'x_');
      await c.setLook(GlassLook.standard);
      await c.setBlur(GlassBlur.off);
      await c.setTransparency(120);
      expect(c.value.transparency, GlassAppearance.maxTransparency);

      final again = await GlassAppearanceController.load(keyPrefix: 'x_');
      expect(
        again.value,
        const GlassAppearance(
          look: GlassLook.standard,
          blur: GlassBlur.off,
          transparency: 100,
        ),
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('x_look'), 'standard');
    });

    test('a controller made in memory does not save', () async {
      SharedPreferences.setMockInitialValues({});
      final c = GlassAppearanceController();
      await c.setTransparency(91);
      expect(c.value.transparency, 91);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });
  });

  testWidgets('LiquidGlassBuilder applies the material and the scope', (
    tester,
  ) async {
    final c = GlassAppearanceController(
      const GlassAppearance(transparency: 90),
    );
    late GlassAppearance seen;
    await tester.pumpWidget(
      LiquidGlassBuilder(
        appearance: c,
        builder: (context, a) => MaterialApp(
          theme: LiquidGlassTheme.light(a),
          home: Builder(
            builder: (context) {
              seen = GlassAppearanceScope.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(seen.transparency, 90);
    expect(GlassMaterial.solid, isFalse);
    expect(GlassMaterial.fill, closeTo(0.10, 1e-9));
    // Overlay glass: the theme tint plus the Transparency fill.
    expect(GlassMaterial.barFill, closeTo(0.30, 1e-9));
    expect(GlassMaterial.modalFill, closeTo(0.30, 1e-9));

    await c.setLook(GlassLook.standard);
    await tester.pump();
    expect(seen.look, GlassLook.standard);
    expect(GlassMaterial.solid, isTrue);
  });

  test('theme: same shapes in light and dark, glass vs standard', () {
    for (final look in GlassLook.values) {
      final a = GlassAppearance(look: look);
      applyGlassAppearance(a);
      final light = LiquidGlassTheme.light(a);
      final dark = LiquidGlassTheme.dark(a);
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.cardTheme.shape, isA<RoundedRectangleBorder>());
      expect(
        (light.cardTheme.shape! as RoundedRectangleBorder).borderRadius,
        (dark.cardTheme.shape! as RoundedRectangleBorder).borderRadius,
      );
      expect(
        light.scaffoldBackgroundColor == Colors.transparent,
        look == GlassLook.glass,
      );
    }
  });
}
