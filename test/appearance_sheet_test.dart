// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

/// Settings > Appearance sheet in light and dark, Liquid Glass and Standard.
void main() {
  Future<GlassAppearanceController> open(
    WidgetTester tester, {
    required ThemeMode mode,
    GlassLook look = GlassLook.glass,
    Locale locale = const Locale('en'),
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final controller = GlassAppearanceController(GlassAppearance(look: look));
    late BuildContext ctx;
    await tester.pumpWidget(
      LiquidGlassBuilder(
        appearance: controller,
        builder: (context, a) => MaterialApp(
          theme: LiquidGlassTheme.light(a),
          darkTheme: LiquidGlassTheme.dark(a),
          themeMode: mode,
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('id')],
          // ignore: deprecated_member_use
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Builder(
              builder: (c) {
                ctx = c;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    GlassAppearanceSheet.show(ctx, controller: controller);
    await tester.pumpAndSettle();
    return controller;
  }

  double sheetHeight(WidgetTester tester) =>
      tester.getSize(find.byType(GlassSheetSurface)).height;

  testWidgets('close button sits concentric in the corner and closes', (
    tester,
  ) async {
    await open(tester, mode: ThemeMode.light, locale: const Locale('id'));
    final button = find.byType(GlassSheetCloseButton);
    expect(button, findsOneWidget);
    expect(find.byTooltip('Tutup'), findsOneWidget);
    final sheet = tester.getRect(find.byType(GlassSheetSurface));
    final rect = tester.getRect(button);
    // 16 dp from the top and the side of the glass (the surface's box
    // includes the floating margin): concentric with the 38 dp corner.
    expect(
      sheet.right - GlassSheetSurface.floatingMargin - rect.right,
      closeTo(GlassSheetCloseButton.inset, 0.5),
    );
    expect(rect.top - sheet.top, closeTo(GlassSheetCloseButton.inset, 0.5));
    expect(rect.width, GlassSheetCloseButton.size);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(GlassSheetSurface), findsNothing);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final size in const [
      Size(360, 640),
      Size(390, 844),
      Size(820, 1180),
    ]) {
      testWidgets('Liquid Glass sheet is 72% of the screen '
          '(${mode.name}, ${size.width.toInt()}x${size.height.toInt()})', (
        tester,
      ) async {
        await open(tester, mode: mode, size: size);
        expect(
          sheetHeight(tester),
          closeTo(size.height * GlassAppearanceSheet.heightFactor, 1),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Standard sheet fits its content (${mode.name})', (
      tester,
    ) async {
      await open(tester, mode: mode, look: GlassLook.standard);
      expect(
        sheetHeight(tester),
        lessThan(844 * GlassAppearanceSheet.heightFactor),
      );
      expect(find.text('Glass transparency'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('slider previews; Apply changes the app', (tester) async {
    final c = await open(tester, mode: ThemeMode.light);
    expect(find.text('In use: 95%'), findsOneWidget);
    final slider = find.byType(GlassSlider);
    await tester.drag(slider, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(c.value.transparency, 95, reason: 'preview only');
    expect(find.text('Preview 100%'), findsOneWidget);

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(c.value.transparency, 100);
    expect(find.text('In use: 100%'), findsOneWidget);
  });

  testWidgets('choosing Standard hides Transparency', (tester) async {
    final c = await open(tester, mode: ThemeMode.dark);
    await tester.tap(find.text('Standard'));
    await tester.pumpAndSettle();
    expect(c.value.look, GlassLook.standard);
    expect(find.text('Glass transparency'), findsNothing);
  });

  testWidgets('Indonesian texts follow the locale', (tester) async {
    await open(tester, mode: ThemeMode.light, locale: const Locale('id'));
    expect(find.text('Tampilan'), findsOneWidget);
    expect(find.text('Transparansi kaca'), findsOneWidget);
    expect(find.text('Terapkan'), findsOneWidget);
  });
}
