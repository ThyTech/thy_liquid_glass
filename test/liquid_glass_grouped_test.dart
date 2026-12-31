// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

void main() {
  Future<RenderBackdropFilter> pump(
    WidgetTester tester, {
    bool? grouped,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BackdropGroup(
          child: Center(
            child: grouped == null
                ? const LiquidGlass(
                    blur: true,
                    child: SizedBox(width: 80, height: 40),
                  )
                : LiquidGlass(
                    blur: true,
                    grouped: grouped,
                    child: const SizedBox(width: 80, height: 40),
                  ),
          ),
        ),
      ),
    );
    return tester.renderObject<RenderBackdropFilter>(
      find.byType(BackdropFilter),
    );
  }

  testWidgets('LiquidGlass blur reads the shared backdrop by default', (
    tester,
  ) async {
    final filter = await pump(tester);
    expect(filter.backdropKey, isNotNull);
  });

  testWidgets('grouped: false gives the glass its own backdrop', (
    tester,
  ) async {
    final filter = await pump(tester, grouped: false);
    expect(filter.backdropKey, isNull);
  });
}
