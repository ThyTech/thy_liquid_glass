// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

Widget _sheet({required bool glassUnderHeader}) => MaterialApp(
  home: Scaffold(
    body: GlassSinkHeader(
      overlayHeader: true,
      dark: false,
      glassUnderHeader: glassUnderHeader,
      header: const SizedBox(height: 60, child: Text('Title')),
      bodyBuilder: (_, top) => ListView(
        padding: EdgeInsets.only(top: top),
        children: [
          for (var i = 0; i < 40; i++)
            SizedBox(height: 48, child: Text('Row $i')),
        ],
      ),
    ),
  ),
);

bool _hasMask(WidgetTester tester) =>
    tester.layers.any((layer) => layer is ShaderMaskLayer);

void main() {
  testWidgets('body has no mask layer while the mask changes nothing', (
    tester,
  ) async {
    // A mask layer would make glass in the body blur only the body's own
    // pixels instead of the page behind the sheet.
    await tester.pumpWidget(_sheet(glassUnderHeader: false));
    await tester.pumpAndSettle();
    expect(_hasMask(tester), isFalse);

    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(_hasMask(tester), isTrue, reason: 'content fades under the title');

    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(_hasMask(tester), isFalse);
    expect(find.text('Row 0'), findsOneWidget);
  });

  testWidgets('title glass: never a mask layer, even scrolled', (tester) async {
    await tester.pumpWidget(_sheet(glassUnderHeader: true));
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(_hasMask(tester), isFalse);
  });

  testWidgets('header lens is at full strength as soon as content scrolls', (
    tester,
  ) async {
    final c = GlassAppearanceController(const GlassAppearance());
    addTearDown(c.dispose);
    Future<void> pumpBar(bool scrolled) => tester.pumpWidget(
      LiquidGlassBuilder(
        appearance: c,
        builder: (context, a) => MaterialApp(
          theme: LiquidGlassTheme.light(a),
          home: SizedBox(
            height: 60,
            child: GlassBar(scrolled: scrolled, child: const SizedBox()),
          ),
        ),
      ),
    );

    await pumpBar(false);
    await tester.pumpAndSettle();
    await pumpBar(true);
    // First frame: no fade-in for the lens, text entering bends right away.
    final lens = tester.widget<GlassLensDistortion>(
      find.byType(GlassLensDistortion),
    );
    expect(lens.enabled, isTrue);
    expect(lens.edges, LensEdges.bottomOnly);
  });

  test('bar lens band is as wide as the nav bar\'s, within 24-48 dp', () {
    // Nav bar: 0.42 x its 64 dp height.
    expect(GlassBar.lensDepthFor(64), closeTo(64 * 0.42, 1e-9));
    expect(GlassBar.lensDepthFor(30), 24);
    expect(GlassBar.lensDepthFor(200), 48);
  });
}
