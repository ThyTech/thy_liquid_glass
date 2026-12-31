// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thy_liquid_glass/thy_liquid_glass.dart';

void main() {
  // HP navigasi gestur (inset bawah 0): jarak bawah minimal sheet hilang saat
  // keyboard muncul. Kolom input di sheet tidak boleh dibangun ulang /
  // kehilangan fokus karenanya (keyboard dulu langsung menutup lagi).
  testWidgets('input in glass sheet keeps focus when keyboard opens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);

    final focus = FocusNode();
    addTearDown(focus.dispose);
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );

    showAppModalBottomSheet<void>(
      context: ctx,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: TextField(focusNode: focus),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    final before = tester.state(find.byType(EditableText));

    // Keyboard muncul.
    tester.view.viewInsets = const FakeViewPadding(bottom: 800);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(focus.hasFocus, isTrue);
    expect(tester.state(find.byType(EditableText)), same(before));
  });
}
