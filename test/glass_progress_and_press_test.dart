// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

Widget _app(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme,
  home: Scaffold(
    body: Center(child: SizedBox(width: 200, child: child)),
  ),
);

void main() {
  testWidgets('progress bar animates to value and exposes percent', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const GlassProgressBar(value: 0.25, color: Colors.blue)),
    );
    await tester.pumpAndSettle();
    final semantics = tester.getSemantics(find.byType(GlassProgressBar));
    expect(semantics.value, '25%');

    await tester.pumpWidget(
      _app(const GlassProgressBar(value: 0.8, color: Colors.blue)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    // Masih bergerak (animasi), belum langsung lompat.
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.byType(GlassProgressBar)).value, '80%');
    expect(tester.getSize(find.byType(GlassProgressBar)).width, 200);
  });

  testWidgets('indeterminate progress bar keeps animating', (tester) async {
    await tester.pumpWidget(
      _app(const GlassProgressBar(value: null, color: Colors.blue)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.hasRunningAnimations, isTrue);
    // Lepas widget: controller dibuang tanpa error.
    await tester.pumpWidget(_app(const SizedBox()));
  });

  testWidgets('glass button shows touch glow while pressed', (tester) async {
    final style = glassButtonStyle(const ButtonStyle(), dark: false);
    var taps = 0;
    await tester.pumpWidget(
      _app(
        FilledButton(
          style: style,
          onPressed: () => taps++,
          child: const Text('Simpan'),
        ),
      ),
    );

    final g = await tester.startGesture(tester.getCenter(find.text('Simpan')));
    await tester.pump(const Duration(milliseconds: 200));
    final ink = Material.of(tester.element(find.text('Simpan')));
    expect(
      (ink as dynamic).debugInkFeatures.any((f) => f is GlassPressGlow),
      isTrue,
    );
    await g.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(
      (ink as dynamic).debugInkFeatures.any((f) => f is GlassPressGlow),
      isFalse,
    );
  });

  // Tampilan kaca: rona tombol digambar permukaan kaca, latar Material
  // transparan agar blur membaca halaman.
  Future<LiquidGlass> surfaceOf(WidgetTester tester, ButtonStyle style) async {
    await tester.pumpWidget(
      _app(
        ElevatedButton(style: style, onPressed: () {}, child: const Text('OK')),
      ),
    );
    return tester.widget<LiquidGlass>(
      find.descendant(
        of: find.byType(ElevatedButton),
        matching: find.byType(LiquidGlass),
      ),
    );
  }

  testWidgets(
    'primary (accent) buttons are prominent tinted glass, others clear',
    (tester) async {
      const navy = Color(0xFF27374D);
      final prominent = glassButtonStyle(
        ElevatedButton.styleFrom(backgroundColor: navy),
        dark: false,
      );
      expect(prominent.foregroundColor!.resolve(const {}), Colors.white);
      expect(prominent.backgroundColor!.resolve(const {}), Colors.transparent);
      final glass = await surfaceOf(tester, prominent);
      final hsl = HSLColor.fromColor(glass.tint!);
      expect(hsl.hue, inInclusiveRange(200, 230)); // biru
      expect(glass.colors!.every((c) => c.a < 1), isTrue); // tetap kaca

      final red = glassButtonStyle(
        ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
        dark: false,
      );
      expect(red.foregroundColor!.resolve(const {}), Colors.white);
      expect(
        HSLColor.fromColor((await surfaceOf(tester, red)).tint!).hue,
        lessThan(10),
      ); // tetap merah

      final outlined = glassButtonStyle(
        OutlinedButton.styleFrom(backgroundColor: navy),
        dark: false,
        outlined: true,
      );
      expect(outlined.foregroundColor!.resolve(const {}), isNot(Colors.white));
      expect((await surfaceOf(tester, outlined)).tint, isNull);

      final grey = glassButtonStyle(
        ElevatedButton.styleFrom(backgroundColor: Colors.grey.shade200),
        dark: false,
      );
      expect(grey.foregroundColor!.resolve(const {}), isNot(Colors.white));

      final disabled = prominent.foregroundColor!.resolve(const {
        WidgetState.disabled,
      })!;
      expect(disabled.a, lessThan(0.5));
    },
  );

  for (final dark in [false, true]) {
    testWidgets('FilledButton is prominent tinted glass in the '
        '${dark ? 'dark' : 'light'} glass theme', (tester) async {
      const appearance = GlassAppearance();
      await tester.pumpWidget(
        _app(
          FilledButton(onPressed: () {}, child: const Text('OK')),
          theme: dark
              ? LiquidGlassTheme.dark(appearance)
              : LiquidGlassTheme.light(appearance),
        ),
      );
      final glass = tester.widget<LiquidGlass>(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(LiquidGlass),
        ),
      );
      expect(glass.tint, isNotNull);
    });
  }

  Finder glassIn(Type button) => find.descendant(
    of: find.byType(button),
    matching: find.byType(LiquidGlass),
  );

  Widget textAndIcon() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      TextButton(onPressed: () {}, child: const Text('Cancel')),
      IconButton(onPressed: () {}, icon: const Icon(Icons.tune)),
    ],
  );

  for (final dark in [false, true]) {
    testWidgets('TextButton and IconButton are clear glass in the '
        '${dark ? 'dark' : 'light'} glass theme', (tester) async {
      const appearance = GlassAppearance();
      await tester.pumpWidget(
        _app(
          textAndIcon(),
          theme: dark
              ? LiquidGlassTheme.dark(appearance)
              : LiquidGlassTheme.light(appearance),
        ),
      );
      for (final type in [TextButton, IconButton]) {
        expect(tester.widget<LiquidGlass>(glassIn(type)).tint, isNull);
      }
    });
  }

  testWidgets('Standard look keeps TextButton and IconButton plain', (
    tester,
  ) async {
    const appearance = GlassAppearance(look: GlassLook.standard);
    await tester.pumpWidget(
      _app(textAndIcon(), theme: LiquidGlassTheme.light(appearance)),
    );
    expect(find.byType(LiquidGlass), findsNothing);
  });

  testWidgets('icon buttons inside a text field stay plain', (tester) async {
    await tester.pumpWidget(
      _app(
        TextField(
          decoration: InputDecoration(
            suffixIcon: IconButton(
              onPressed: () {},
              icon: const Icon(Icons.visibility),
            ),
          ),
        ),
        theme: LiquidGlassTheme.light(const GlassAppearance()),
      ),
    );
    expect(find.byType(IconButton), findsOneWidget);
    expect(glassIn(IconButton), findsNothing);
  });

  test('Standard look keeps solid button fills without a glass surface', () {
    final solid = GlassMaterial.solid;
    addTearDown(() => GlassMaterial.solid = solid);
    GlassMaterial.solid = true;
    const navy = Color(0xFF27374D);
    final style = glassButtonStyle(
      ElevatedButton.styleFrom(backgroundColor: navy),
      dark: false,
    );
    expect(style.backgroundBuilder, isNull);
    expect(style.backgroundColor!.resolve(const {})!.a, 1);
  });

  testWidgets('glass dialog lays out its glass action buttons', (tester) async {
    // AlertDialog asks its actions for intrinsic sizes; the glass button
    // surface must support that (no LayoutBuilder inside).
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Title'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('OK'),
                  ),
                ],
              ),
            ),
            child: const Text('Open'),
          ),
        ),
        theme: LiquidGlassTheme.light(const GlassAppearance()),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('OK'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  for (final floating in [true, false]) {
    testWidgets('glass sheet floating: $floating', (tester) async {
      // A phone screen (sheets are at most 640 dp wide).
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppModalBottomSheet<void>(
                context: context,
                floating: floating,
                builder: (_) =>
                    const SizedBox(height: 120, width: double.infinity),
              ),
              child: const Text('Open'),
            ),
          ),
          theme: LiquidGlassTheme.light(const GlassAppearance()),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final screen = tester.getRect(find.byType(Scaffold));
      // The sheet's own clip (its rounded glass shape).
      final shape = floating
          ? GlassSheetSurface.floatingRadius
          : GlassSheetSurface.radius;
      final glass = tester.getRect(
        find.byWidgetPredicate(
          (w) => w is ClipRRect && w.borderRadius == shape,
        ),
      );
      // Floating: inset from the sides and the bottom of the screen.
      final inset = floating ? GlassSheetSurface.floatingMargin : 0.0;
      expect(glass.left, screen.left + inset);
      expect(glass.right, screen.right - inset);
      expect(glass.bottom, screen.bottom - inset);
    });
  }

  testWidgets('a held glass button is not cut off at its resting size', (
    tester,
  ) async {
    // Flutter clips a button with a backgroundBuilder to its shape; the
    // glass shape must leave room for the swollen surface.
    await tester.pumpWidget(
      _app(
        OutlinedButton(onPressed: () {}, child: const Text('Glass')),
        theme: LiquidGlassTheme.light(const GlassAppearance()),
      ),
    );
    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(OutlinedButton),
        matching: find.byType(Material),
      ),
    );
    final rect = Offset.zero & tester.getSize(find.byType(OutlinedButton));
    final clip = material.shape!.getOuterPath(rect).getBounds();
    expect(clip.width, greaterThan(rect.width));
    expect(clip.height, greaterThan(rect.height));
    expect(clip.center.dx, moreOrLessEquals(rect.center.dx, epsilon: 0.01));
    expect(clip.center.dy, moreOrLessEquals(rect.center.dy, epsilon: 0.01));
  });

  testWidgets('GlassPressSwell grows only while pressed', (tester) async {
    Future<Rect> rectWhen(bool pressed) async {
      await tester.pumpWidget(
        _app(
          Center(
            child: GlassPressSwell(
              pressed: pressed,
              child: const SizedBox(key: Key('chip'), width: 100, height: 40),
            ),
          ),
          theme: LiquidGlassTheme.light(const GlassAppearance()),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getRect(find.byKey(const Key('chip')));
    }

    final rest = await rectWhen(false);
    final held = await rectWhen(true);
    // 10% bigger (16 dp at most in width), around the same center.
    expect(held.width, moreOrLessEquals(110, epsilon: 0.01));
    expect(held.height, moreOrLessEquals(44, epsilon: 0.01));
    expect(held.center.dx, moreOrLessEquals(rest.center.dx, epsilon: 0.01));
    final released = await rectWhen(false);
    expect(released.width, moreOrLessEquals(rest.width, epsilon: 0.01));
  });

  testWidgets('GlassGroupTile swells only while pressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        GlassGroupTile(
          onTap: () => taps++,
          child: const SizedBox(key: Key('row'), height: 40),
        ),
        theme: LiquidGlassTheme.light(const GlassAppearance()),
      ),
    );
    final rest = tester.getRect(find.byKey(const Key('row')));
    final gesture = await tester.startGesture(rest.center);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    final held = tester.getRect(find.byKey(const Key('row')));
    expect(held.width, greaterThan(rest.width));
    expect(held.center.dx, moreOrLessEquals(rest.center.dx, epsilon: 0.01));
    await gesture.up();
    await tester.pumpAndSettle();
    final released = tester.getRect(find.byKey(const Key('row')));
    expect(released.width, moreOrLessEquals(rest.width, epsilon: 0.01));
    expect(taps, 1);
  });

  testWidgets('GlassTouchSwell swells while touched, not while scrolling', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Center(
          child: GlassTouchSwell(
            child: SizedBox(
              key: Key('field'),
              width: 100,
              height: 40,
              // Hit-testable, like a text field.
              child: ColoredBox(color: Color(0x00000000)),
            ),
          ),
        ),
        theme: LiquidGlassTheme.light(const GlassAppearance()),
      ),
    );
    final field = find.byKey(const Key('field'));
    double width() => tester.getRect(field).width;
    expect(width(), moreOrLessEquals(100, epsilon: 0.01));

    // Held: swells; lifted: settles.
    final hold = await tester.startGesture(tester.getCenter(field));
    await tester.pumpAndSettle();
    expect(width(), moreOrLessEquals(110, epsilon: 0.01));
    await hold.up();
    await tester.pumpAndSettle();
    expect(width(), moreOrLessEquals(100, epsilon: 0.01));

    // Moved past the touch slop (a scroll): settles while still down.
    final drag = await tester.startGesture(tester.getCenter(field));
    await tester.pumpAndSettle();
    await drag.moveBy(const Offset(0, 30));
    await tester.pumpAndSettle();
    expect(width(), moreOrLessEquals(100, epsilon: 0.01));
    await drag.up();
  });
}
