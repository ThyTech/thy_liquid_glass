// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

Future<ValueNotifier<String>> _pump(
  WidgetTester t, {
  bool enabled = true,
  bool lastEnabled = true,
}) async {
  final value = ValueNotifier('a');
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: ValueListenableBuilder<String>(
              valueListenable: value,
              builder: (_, v, _) => GlassSegmentedControl<String>(
                segments: [
                  const GlassSegment(value: 'a', label: 'A'),
                  const GlassSegment(value: 'b', label: 'B', badge: 3),
                  GlassSegment(value: 'c', label: 'C', enabled: lastEnabled),
                ],
                selected: v,
                onChanged: enabled ? (n) => value.value = n : null,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return value;
}

void main() {
  testWidgets('ketuk memilih segmen', (t) async {
    final v = await _pump(t);
    await t.tap(find.text('C'));
    await t.pumpAndSettle();
    expect(v.value, 'c');
    expect(find.text('3'), findsOneWidget); // badge
  });

  testWidgets('geser memilih segmen di bawah jari', (t) async {
    final v = await _pump(t);
    final rect = t.getRect(find.byType(GlassSegmentedControl<String>));
    final g = await t.startGesture(Offset(rect.left + 40, rect.center.dy));
    for (var x = 60.0; x <= 150; x += 15) {
      await g.moveTo(Offset(rect.left + x, rect.center.dy));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(v.value, 'b');
  });

  testWidgets('segmen nonaktif & kontrol nonaktif tidak bisa dipilih', (
    t,
  ) async {
    var v = await _pump(t, lastEnabled: false);
    await t.tap(find.text('C'));
    await t.pumpAndSettle();
    expect(v.value, 'a');

    v = await _pump(t, enabled: false);
    await t.tap(find.text('B'));
    await t.pumpAndSettle();
    expect(v.value, 'a');
  });
}
