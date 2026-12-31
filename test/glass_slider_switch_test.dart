// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

/// Pumps [child] inside a Liquid Glass (or Standard) app, 300 dp wide.
Future<void> _pump(
  WidgetTester t,
  Widget child, {
  bool glass = true,
  TextDirection dir = TextDirection.ltr,
}) async {
  final c = GlassAppearanceController(
    GlassAppearance(look: glass ? GlassLook.glass : GlassLook.standard),
  );
  addTearDown(c.dispose);
  await t.pumpWidget(
    LiquidGlassBuilder(
      appearance: c,
      builder: (context, a) => MaterialApp(
        theme: LiquidGlassTheme.light(a),
        home: Directionality(
          textDirection: dir,
          child: Scaffold(
            body: Center(child: SizedBox(width: 300, child: child)),
          ),
        ),
      ),
    ),
  );
}

Widget _slider(
  ValueNotifier<double> v, {
  int? divisions,
  bool enabled = true,
  List<String>? log,
}) => ValueListenableBuilder<double>(
  valueListenable: v,
  builder: (_, value, _) => GlassSlider(
    value: value,
    divisions: divisions,
    semanticsLabel: 'Volume',
    onChangeStart: log == null ? null : (_) => log.add('start'),
    onChangeEnd: log == null ? null : (_) => log.add('end'),
    onChanged: enabled ? (n) => v.value = n : null,
  ),
);

Widget _switch(ValueNotifier<bool> v, {bool accept = true}) =>
    ValueListenableBuilder<bool>(
      valueListenable: v,
      builder: (_, value, _) => Align(
        alignment: Alignment.centerLeft,
        child: GlassSwitch(
          value: value,
          semanticsLabel: 'Wi-Fi',
          onChanged: (n) {
            if (accept) v.value = n;
          },
        ),
      ),
    );

void main() {
  group('GlassSlider', () {
    testWidgets('tap jumps to the tapped spot', (t) async {
      final v = ValueNotifier(0.5);
      final log = <String>[];
      await _pump(t, _slider(v, log: log));
      final box = t.getRect(find.byType(GlassSlider));
      await t.tapAt(Offset(box.right - 1, box.center.dy));
      await t.pumpAndSettle();
      expect(v.value, 1.0);
      expect(log, ['start', 'end']);
    });

    testWidgets('drag moves the value and lifts the thumb', (t) async {
      final v = ValueNotifier(0.0);
      await _pump(t, _slider(v));
      final g = await t.startGesture(t.getCenter(find.byType(GlassKnob)));
      await g.moveBy(const Offset(40, 0));
      await g.moveBy(const Offset(100, 0));
      await t.pump();
      expect(t.widget<GlassKnob>(find.byType(GlassKnob)).lifted, isTrue);
      expect(v.value, greaterThan(0.4));
      await g.up();
      await t.pumpAndSettle();
      expect(t.widget<GlassKnob>(find.byType(GlassKnob)).lifted, isFalse);
    });

    testWidgets('holding the thumb still lifts it; release settles', (t) async {
      final v = ValueNotifier(0.5);
      await _pump(t, _slider(v));
      final knob = find.descendant(
        of: find.byType(GlassKnob),
        matching: find.byType(LiquidGlass),
      );
      final rest = t.getSize(knob).height;
      final g = await t.startGesture(t.getCenter(find.byType(GlassKnob)));
      await t.pump(const Duration(milliseconds: 150));
      await t.pumpAndSettle();
      expect(t.getSize(knob).height, greaterThan(rest));
      await g.up();
      await t.pumpAndSettle();
      expect(t.getSize(knob).height, rest);
    });

    testWidgets('divisions snap to steps', (t) async {
      final v = ValueNotifier(0.0);
      await _pump(t, _slider(v, divisions: 4));
      final box = t.getRect(find.byType(GlassSlider));
      await t.tapAt(Offset(box.left + box.width * 0.6, box.center.dy));
      await t.pumpAndSettle();
      expect(v.value, 0.5);
    });

    testWidgets('right-to-left: the leading side is on the right', (t) async {
      final v = ValueNotifier(0.5);
      await _pump(t, _slider(v), dir: TextDirection.rtl);
      final box = t.getRect(find.byType(GlassSlider));
      await t.tapAt(Offset(box.left + 1, box.center.dy));
      await t.pumpAndSettle();
      expect(v.value, 1.0);
    });

    testWidgets('screen reader value and increase action', (t) async {
      final handle = t.ensureSemantics();
      final v = ValueNotifier(0.5);
      await _pump(t, _slider(v, divisions: 4));
      final node = t.getSemantics(find.byType(GlassSlider));
      expect(node.label, 'Volume');
      expect(node.value, '50%');
      expect(node.increasedValue, '75%');
      t.semantics.performAction(
        find.semantics.byLabel('Volume'),
        SemanticsAction.increase,
      );
      await t.pumpAndSettle();
      expect(v.value, 0.75);
      handle.dispose();
    });

    testWidgets('disabled ignores gestures', (t) async {
      final v = ValueNotifier(0.5);
      await _pump(t, _slider(v, enabled: false));
      final box = t.getRect(find.byType(GlassSlider));
      await t.tapAt(Offset(box.right - 1, box.center.dy));
      await t.pumpAndSettle();
      expect(v.value, 0.5);
    });
  });

  group('GlassSwitch', () {
    double thumbX(WidgetTester t) => t.getCenter(find.byType(GlassKnob)).dx;

    testWidgets('tap toggles and the thumb slides over', (t) async {
      final v = ValueNotifier(false);
      await _pump(t, _switch(v));
      final off = thumbX(t);
      await t.tap(find.byType(GlassSwitch));
      await t.pumpAndSettle();
      expect(v.value, isTrue);
      expect(thumbX(t), greaterThan(off + 20));
      expect(t.getSize(find.byType(GlassSwitch)), GlassSwitch.size);
    });

    testWidgets('drag past the middle toggles', (t) async {
      final v = ValueNotifier(false);
      await _pump(t, _switch(v));
      await t.drag(find.byType(GlassKnob), const Offset(30, 0));
      await t.pumpAndSettle();
      expect(v.value, isTrue);
    });

    testWidgets('a parent that keeps the old value gets the thumb back', (
      t,
    ) async {
      final v = ValueNotifier(false);
      await _pump(t, _switch(v, accept: false));
      final off = thumbX(t);
      await t.drag(find.byType(GlassKnob), const Offset(30, 0));
      await t.pumpAndSettle();
      expect(v.value, isFalse);
      expect(thumbX(t), moreOrLessEquals(off, epsilon: 0.5));
    });

    testWidgets('semantics: toggled state and label', (t) async {
      final handle = t.ensureSemantics();
      final v = ValueNotifier(true);
      await _pump(t, _switch(v));
      expect(
        t.getSemantics(find.byType(GlassSwitch)),
        isSemantics(label: 'Wi-Fi', hasToggledState: true, isToggled: true),
      );
      handle.dispose();
    });

    testWidgets('Standard look: knob never lifts', (t) async {
      final v = ValueNotifier(false);
      await _pump(t, _switch(v), glass: false);
      final g = await t.startGesture(t.getCenter(find.byType(GlassKnob)));
      await t.pump(const Duration(milliseconds: 300));
      // Rest size: the knob is not grown in the Standard look.
      final knob = find.descendant(
        of: find.byType(GlassKnob),
        matching: find.byType(LiquidGlass),
      );
      expect(t.getSize(knob), const Size(38, 24));
      await g.up();
      await t.pumpAndSettle();
    });

    testWidgets('rests inside the track, lifts only while held', (t) async {
      final v = ValueNotifier(false);
      await _pump(t, _switch(v));
      final knob = find.descendant(
        of: find.byType(GlassKnob),
        matching: find.byType(LiquidGlass),
      );
      // At rest: inside the 28 dp track.
      expect(t.getSize(knob).height, lessThan(28));
      final g = await t.startGesture(t.getCenter(find.byType(GlassKnob)));
      await t.pump(const Duration(milliseconds: 150));
      await t.pumpAndSettle();
      // Held: a bubble past the track.
      expect(t.getSize(knob).height, greaterThan(GlassSwitch.size.height));
      await g.up();
      await t.pumpAndSettle();
      // Released (after a tap it settles once it slid over): normal again.
      expect(t.getSize(knob).height, lessThan(28));
    });
  });

  group('floating options', () {
    testWidgets('segmented control with a floating glass thumb', (t) async {
      final v = ValueNotifier('a');
      await _pump(
        t,
        ValueListenableBuilder<String>(
          valueListenable: v,
          builder: (_, s, _) => GlassSegmentedControl<String>(
            floatingThumb: true,
            segments: const [
              GlassSegment(value: 'a', label: 'A'),
              GlassSegment(value: 'b', label: 'B'),
            ],
            selected: s,
            onChanged: (n) => v.value = n,
          ),
        ),
      );
      final knob = find.byType(GlassKnob);
      expect(knob, findsOneWidget);
      // At rest the thumb sits inside the 44 dp track.
      expect(t.getSize(knob).height, lessThan(44));
      // Held, it lifts into a bubble past the track.
      final hold = await t.startGesture(t.getCenter(find.text('A')));
      await t.pumpAndSettle();
      final bubble = find.descendant(
        of: knob,
        matching: find.byType(GlassLensDistortion),
      );
      expect(t.getSize(bubble.first).height, greaterThan(44));
      await hold.up();
      await t.pumpAndSettle();
      // Released: back to its normal size inside the track.
      expect(t.getSize(bubble.first).height, lessThan(44));
      await t.tap(find.text('B'));
      await t.pumpAndSettle();
      expect(v.value, 'b');
    });

    testWidgets('nav bar with a floating glass lens', (t) async {
      var index = 0;
      await _pump(
        t,
        StatefulBuilder(
          builder: (context, setState) => SizedBox(
            height: 64,
            child: GlassNavBar(
              floatingLens: true,
              fill: kGlassFill,
              items: const [
                GlassNavItem(Icons.home_outlined, Icons.home, 'Home'),
                GlassNavItem(Icons.search, Icons.search, 'Search'),
              ],
              index: index,
              onChanged: (i) => setState(() => index = i),
              blur: true,
              dark: false,
              active: Colors.blue,
              inactive: Colors.grey,
            ),
          ),
        ),
      );
      expect(find.byType(GlassKnob), findsOneWidget);
      // At rest the lens sits inside the 64 dp bar (macOS Dock highlight).
      final knob = find.byType(GlassKnob);
      expect(t.getSize(knob).height, lessThan(64));
      // Held, it lifts into a bubble that sticks out of the bar.
      final hold = await t.startGesture(t.getCenter(find.text('Home')));
      await t.pumpAndSettle();
      final bubble = find.descendant(
        of: knob,
        matching: find.byType(GlassLensDistortion),
      );
      expect(t.getSize(bubble.first).height, greaterThan(64));
      await hold.up();
      await t.pumpAndSettle();
      // Released: back to its normal size inside the bar.
      expect(t.getSize(bubble.first).height, lessThan(64));
      await t.tap(find.text('Search'));
      await t.pumpAndSettle();
      expect(index, 1);
    });
  });
}
