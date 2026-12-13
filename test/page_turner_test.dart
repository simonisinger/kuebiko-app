import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/widget/reader/page_turner.dart';

void main() {
  late int page;

  Future<void> show(
    WidgetTester tester, {
    int start = 10,
    int count = 20,
    bool spread = false,
    bool rightToLeft = false,
    bool still = false,
  }) async {
    tester.view.physicalSize = Size(spread ? 1200 : 375, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    page = start;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: tester.view.physicalSize, disableAnimations: still),
          child: StatefulBuilder(
            builder: (context, refresh) => PageTurner(
              page: page,
              pageCount: count,
              spread: spread,
              rightToLeft: rightToLeft,
              paper: Colors.white,
              onPage: (value) => refresh(() => page = value),
              onTapMiddle: () {},
              builder: (_, number) => Center(child: Text('page $number')),
            ),
          ),
        ),
      ),
    );
  }

  final turner = find.byType(PageTurner);

  testWidgets('a page turns with the finger, a short pull falls back', (tester) async {
    await show(tester);
    await tester.timedDrag(turner, const Offset(-40, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(page, 10);
    await tester.timedDrag(turner, const Offset(-300, 0), const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(page, 11);
    await tester.fling(turner, const Offset(120, 0), 900);
    await tester.pumpAndSettle();
    expect(page, 10);
  });

  testWidgets('books from right to left turn to the other side', (tester) async {
    await show(tester, rightToLeft: true);
    await tester.fling(turner, const Offset(150, 0), 900);
    await tester.pumpAndSettle();
    expect(page, 11);
    await tester.tapAt(const Offset(350, 380));
    await tester.pumpAndSettle();
    expect(page, 10);
  });

  testWidgets('the leaf is on its way before the number changes', (tester) async {
    await show(tester);
    await tester.tapAt(const Offset(350, 380));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(page, 10);
    expect(find.descendant(of: turner, matching: find.byType(ClipPath)), findsNWidgets(2));
    await tester.pumpAndSettle();
    expect(page, 11);
  });

  testWidgets('fast taps are all counted', (tester) async {
    await show(tester);
    for (var i = 0; i < 4; i++) {
      await tester.tapAt(const Offset(350, 380));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pumpAndSettle();
    expect(page, 14);
  });

  testWidgets('an open book turns two pages and stops at both ends', (tester) async {
    await show(tester, start: 16, spread: true);
    expect(find.text('page 15'), findsOneWidget);
    expect(find.text('page 16'), findsOneWidget);
    for (final expected in [17, 20, 20]) {
      await tester.tapAt(const Offset(1150, 380));
      await tester.pumpAndSettle();
      expect(page, expected, reason: 'the last spread counts as read to the end');
    }
    await show(tester, start: 1, spread: true);
    await tester.tapAt(const Offset(50, 380));
    await tester.pumpAndSettle();
    expect(page, 1);
  });

  testWidgets('without animations the page changes at once', (tester) async {
    await show(tester, still: true);
    await tester.tapAt(const Offset(350, 380));
    await tester.pump();
    expect(page, 11);
  });

  test('the fold mirrors the corner exactly and never tears at the spine', () {
    const size = Size(400, 600);
    for (var t = .02; t < .98; t += .02) {
      final fold = PageFold(size, t);
      final corner = MatrixUtils.transformPoint(fold.mirror, const Offset(400, 600));
      expect((corner - Offset(400 * cos(pi * t), 600 - 112 * sin(pi * t))).distance, lessThan(.01));
      expect(fold.flat.contains(const Offset(.5, 1)), isTrue, reason: 'top of the spine at $t');
      expect(fold.flat.contains(const Offset(.5, 599)), isTrue, reason: 'bottom of the spine at $t');
    }
  });
}
