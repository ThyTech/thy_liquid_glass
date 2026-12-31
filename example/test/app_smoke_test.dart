import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';
import 'package:thy_liquid_glass_example/app/example_app.dart';

void main() {
  for (final look in GlassLook.values) {
    testWidgets('tabs, filters and details work (${look.name})', (t) async {
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final glass = GlassAppearanceController(GlassAppearance(look: look));
      addTearDown(glass.dispose);
      await t.pumpWidget(ExampleApp(glass: glass));
      await t.pumpAndSettle();
      expect(find.text('Glass Stays'), findsOneWidget);

      // Filters: Instant Book narrows the results.
      await t.tap(find.byTooltip('Filters'));
      await t.pumpAndSettle();
      expect(find.text('6 stays available'), findsOneWidget);
      await t.tap(find.byType(GlassSwitch));
      await t.pumpAndSettle();
      expect(find.text('4 stays available'), findsOneWidget);
      await t.tap(find.text('Show 4 stays'));
      await t.pumpAndSettle();
      expect(find.text('Alpine Chalet'), findsNothing);

      // Save a stay and find it on the Saved tab.
      await t.tap(find.byTooltip('Save').first);
      await t.pump();
      await t.tap(find.text('Saved'));
      await t.pumpAndSettle();
      expect(find.byTooltip('Remove from saved'), findsOneWidget);

      // Details and back.
      await t.tap(find.text('Explore'));
      await t.pumpAndSettle();
      await t.tap(find.text('Lakeside Cabin'));
      await t.pumpAndSettle();
      expect(find.text('Reserve'), findsOneWidget);
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();

      // Controls tab (has a running indeterminate bar: no pumpAndSettle).
      await t.tap(find.text('Controls'));
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(GlassSlider), findsNWidgets(2));
      expect(find.byType(GlassSwitch), findsNWidgets(2));
    });
  }

  testWidgets('Settings switches the whole app to Indonesian', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final glass = GlassAppearanceController(const GlassAppearance());
    addTearDown(glass.dispose);
    await t.pumpWidget(ExampleApp(glass: glass));
    await t.pumpAndSettle();

    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();
    await t.tap(find.text('Indonesia'));
    await t.pumpAndSettle();
    expect(find.text('Pengaturan'), findsWidgets);
    expect(find.text('BAHASA'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);

    await t.tap(find.text('Jelajah'));
    await t.pumpAndSettle();
    expect(find.text('Marrakech, Maroko'), findsOneWidget);
    expect(find.text('\$190 / malam'), findsOneWidget);
  });

  testWidgets('chips and the guests stepper swell only while held', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final glass = GlassAppearanceController(const GlassAppearance());
    addTearDown(glass.dispose);
    await t.pumpWidget(ExampleApp(glass: glass));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Filters'));
    await t.pumpAndSettle();

    bool swollen(Finder inside) => t
        .widget<GlassPressSwell>(
          find
              .ancestor(of: inside, matching: find.byType(GlassPressSwell))
              .first,
        )
        .pressed;

    for (final target in [find.text('Spa'), find.byTooltip('More guests')]) {
      expect(swollen(target), isFalse);
      final hold = await t.startGesture(t.getCenter(target));
      await t.pump(const Duration(milliseconds: 200));
      expect(swollen(target), isTrue);
      await hold.up();
      await t.pumpAndSettle();
      expect(swollen(target), isFalse);
    }
  });

  testWidgets('a Settings row opens its sheet and reads as one button', (
    t,
  ) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final handle = t.ensureSemantics();
    final glass = GlassAppearanceController(const GlassAppearance());
    addTearDown(glass.dispose);
    await t.pumpWidget(ExampleApp(glass: glass));
    await t.pumpAndSettle();
    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();
    // The label and the tap target are merged for screen readers.
    expect(
      t.getSemantics(find.text('Appearance')),
      matchesSemantics(
        label: 'Appearance',
        isButton: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    await t.tap(find.text('Appearance'));
    await t.pumpAndSettle();
    expect(find.byType(GlassAppearanceSheet), findsOneWidget);
    handle.dispose();
  });
}
