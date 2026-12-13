import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/data/app_state.dart';
import 'package:kuebiko_web_client/widget/book_card.dart';
import 'package:kuebiko_web_client/widget/cover.dart';

import 'fakes.dart';

/// The tasks of a user on a phone, only with touches.
void main() {
  late FakeServer server;
  const phones = TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS});

  Future<AppState> open(WidgetTester tester, String path) =>
      openApp(tester, path, server: server = FakeServer(), size: const Size(375, 760));

  testWidgets('the menu opens, leads to a library and closes', (tester) async {
    await open(tester, '/');
    await tap(tester, find.byTooltip('Menü'));
    await tap(tester, find.widgetWithText(InkWell, 'Manga').last);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Bibliotheken'), findsNothing);
  }, variant: phones);

  testWidgets('pinned libraries can be moved after holding them', (tester) async {
    final state = await open(tester, '/');
    await tap(tester, find.byTooltip('Menü'));
    final finger = await tester.startGesture(tester.getCenter(find.text('Manga')));
    await tester.pump(const Duration(milliseconds: 700));
    for (var i = 0; i < 8; i++) {
      await finger.moveBy(const Offset(0, -8));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await finger.up();
    await settle(tester);
    expect(state.pinned.map((l) => l.name), ['Manga', 'Light Novels']);
  }, variant: phones);

  testWidgets('dots are always visible and open a sheet with every format', (tester) async {
    await open(tester, '/library/2/all');
    await tap(tester, find.descendant(of: find.byType(BookCard).first, matching: find.byIcon(Icons.more_vert)));
    expect(find.text('Als EPUB herunterladen'), findsOneWidget);
    await tap(tester, find.text('Nach PDF konvertieren'));
    expect(server.calls, contains('convert 7 pdf'));
    expect(find.byType(BottomSheet), findsNothing);
  }, variant: phones);

  testWidgets('a long press on the cover opens the sheet, too', (tester) async {
    await open(tester, '/library/2/all');
    await tester.longPress(find.byType(Cover).first);
    await settle(tester);
    expect(find.text('Metadaten bearbeiten'), findsOneWidget);
  }, variant: phones);

  testWidgets('metadata can be edited with the keyboard open', (tester) async {
    await open(tester, '/book/3');
    await tap(tester, find.text('Bearbeiten'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Am Handy geändert');
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('update 3 Am Handy geändert [name]'));
  }, variant: phones);

  testWidgets('rows can be dragged with finger and mouse', (tester) async {
    for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
      await open(tester, '/library/1');
      final row = find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal).at(1);
      await tester.drag(row, const Offset(-250, 0), kind: kind);
      await settle(tester);
      final position = tester
          .state<ScrollableState>(find.descendant(of: row, matching: find.byType(Scrollable)))
          .position;
      expect(position.pixels, greaterThan(100), reason: '$kind');
    }
  });

  testWidgets('targets are large enough for fingers', (tester) async {
    await open(tester, '/library/2/all');
    final dots = find.descendant(of: find.byType(BookCard).first, matching: find.byType(IconButton));
    expect(tester.getSize(dots).width, greaterThanOrEqualTo(40));
    expect(tester.getSize(dots).height, greaterThanOrEqualTo(44));
  }, variant: phones);
}
