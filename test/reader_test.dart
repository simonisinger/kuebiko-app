import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/data/app_state.dart';
import 'package:kuebiko_web_client/services/reader/reading_progress.dart';
import 'package:kuebiko_web_client/services/storage/storage.dart';
import 'package:kuebiko_web_client/widget/reader/page_turner.dart';

import 'fakes.dart';

/// Reads a real EPUB (test/assets/novel.epub: 6 chapters with 22 paragraphs and a heading each).
void main() {
  late FakeServer server;
  late AppState state;

  Future<void> read(WidgetTester tester, {int page = 0, Size size = const Size(375, 760)}) async {
    server = FakeServer();
    server.books[1].page = page;
    state = await openApp(tester, '/', server: server, size: size);
    // unpacking the file is real work, outside of the time of the test
    await tester.runAsync(() async {
      await StorageService.service.files.write('home-2.epub', File('test/assets/novel.epub').openRead());
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(appFor(state, '/read/2'));
    for (var i = 0; i < 40 && find.byType(PageTurner).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.byType(PageTurner), findsOneWidget);
    await settle(tester);
  }

  PageTurner turner(WidgetTester tester) => tester.widget(find.byType(PageTurner));

  testWidgets('a book opens where it was left on the server', (tester) async {
    await read(tester, page: 50);
    final opened = turner(tester);
    expect(opened.page / opened.pageCount, closeTo(.5, .05));
  });

  testWidgets('turning a page is sent in pages of the server and not finished at once', (tester) async {
    await read(tester);
    expect(turner(tester).page, 1);
    await tester.tapAt(const Offset(350, 380));
    await settle(tester);
    expect(turner(tester).page, 2);
    expect(server.calls.last, startsWith('progress 2 '));
    expect(server.books[1].page, inInclusiveRange(1, 15));
    expect(state.book(2)!.isReading, isTrue);
    expect(state.continueReading().first.id, 2);
    await settle(tester);
  });

  testWidgets('the last page finishes the book, then it starts again', (tester) async {
    await read(tester);
    await tester.drag(find.byType(Slider), const Offset(500, 0));
    await settle(tester);
    expect(turner(tester).page, turner(tester).pageCount);
    expect(server.books[1].page, 100);
    expect(state.book(2)!.isFinished, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(appFor(state, '/read/2'));
    for (var i = 0; i < 40 && find.byType(PageTurner).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(turner(tester).page, 1);
  });

  testWidgets('no page has more text than fits', (tester) async {
    for (final size in const [Size(375, 760), Size(1200, 800)]) {
      await read(tester, size: size);
      final pages = turner(tester).pageCount;
      for (var page = 1; page < min(pages, 12); page++) {
        for (final view in tester.widgetList<SingleChildScrollView>(
          find.descendant(of: find.byType(PageTurner), matching: find.byType(SingleChildScrollView)),
        )) {
          final state = tester.state<ScrollableState>(
            find.descendant(of: find.byWidget(view), matching: find.byType(Scrollable)).first,
          );
          expect(state.position.maxScrollExtent, lessThanOrEqualTo(.5), reason: 'page $page of $pages, $size');
        }
        await tester.tapAt(Offset(size.width - 20, size.height / 2));
        await settle(tester);
      }
      await settle(tester);
    }
  });

  testWidgets('chapters have their names and lead to their first page', (tester) async {
    await read(tester);
    await tap(tester, find.byTooltip('Kapitel'));
    expect(find.text('Kapitel 3'), findsOneWidget);
    await tap(tester, find.text('Kapitel 3'));
    expect(find.descendant(of: find.byType(PageTurner), matching: find.text('Kapitel 3')), findsOneWidget);
  });

  testWidgets('a larger font gives more pages and stays at the place', (tester) async {
    await read(tester, page: 50);
    final before = turner(tester);
    await tap(tester, find.byTooltip('Darstellung'));
    await tester.drag(find.byType(Slider).at(1), const Offset(80, 0));
    await settle(tester);
    await tester.tapAt(const Offset(180, 40));
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    final after = turner(tester);
    expect(after.pageCount, greaterThan(before.pageCount));
    expect(after.page / after.pageCount, closeTo(before.page / before.pageCount, .08));
  });

  testWidgets('without a connection the progress is sent later', (tester) async {
    await read(tester);
    server.failure = Exception('offline');
    await tester.tapAt(const Offset(350, 380));
    await settle(tester);
    expect(server.books[1].page, 0);
    server.failure = null;
    await state.load();
    await settle(tester);
    expect(server.books[1].page, greaterThan(0));
  });

  test('positions and pages of the server', () {
    int to(int position, int max) => ReadingProgressService.toServerPage(position, 1000, max);
    expect(to(0, 31), 0);
    expect(to(1, 31), 1, reason: 'opened counts as being read');
    expect(to(999, 31), 30, reason: 'only the end is the end');
    expect(to(1000, 31), 31);
    expect(to(500, 1000), 500);
    expect(to(500, 0), 500, reason: 'the server does not know the number of pages');
    expect(ReadingProgressService.fromServerPage(31, 1000, 31), 1000);
    for (var page = 0; page <= 31; page++) {
      expect(to(ReadingProgressService.fromServerPage(page, 1000, 31), 31), page);
    }
  });
}
