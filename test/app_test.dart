import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/pages/reader_page.dart';
import 'package:kuebiko_web_client/data/app_state.dart';
import 'package:kuebiko_web_client/data/models.dart';
import 'package:kuebiko_web_client/widget/book_card.dart';
import 'package:kuebiko_web_client/widget/cover.dart';

import 'fakes.dart';

void main() {
  late FakeServer server;

  Future<AppState> open(WidgetTester tester, String path, {Size size = const Size(1440, 900), bool admin = true}) {
    server = FakeServer(admin: admin);
    return openApp(tester, path, server: server, size: size);
  }

  for (final size in const [Size(1440, 900), Size(360, 740)]) {
    for (final language in ['de', 'en']) {
      testWidgets('all pages fit ${size.width.toInt()} px, light and dark, $language', (tester) async {
        for (final path in [
          '/', '/libraries', '/library/1', '/library/2/all', '/library/1/series', '/series/1', '/book/1', '/book/3', //
          '/search?q=kupfer', '/search?q=xyz', '/tasks', '/users', '/settings', '/settings/reader', //
          '/settings/profile', '/settings/devices', '/settings/general', '/settings/metadata', '/settings/mail', //
          '/settings/connections', '/servers', '/servers/add/local', '/servers/add/jNovelClub', '/login', //
          '/book/999', '/library/999', '/nope',
        ]) {
          final state = await openApp(tester, path, server: FakeServer(), size: size, locale: Locale(language));
          expect(tester.takeException(), isNull, reason: path);
          state.setThemeMode(ThemeMode.dark);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '$path dark');
        }
      });
    }
  }

  testWidgets('the start page has the rows of all libraries', (tester) async {
    await open(tester, '/', size: const Size(1440, 4000));
    for (final title in [
      'Weiterlesen', 'Neu hinzugefügt in Light Novels', 'Neu erschienen in Manga', 'Vorschläge', 'Nochmal lesen', //
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
  });

  testWidgets('after a finished volume the next one is suggested', (tester) async {
    server = FakeServer();
    server.books[2].page = 0;
    await openApp(tester, '/', server: server, size: const Size(1440, 4000));
    expect(find.text('Als Nächstes'), findsOneWidget);
  });

  testWidgets('pointing at a book shows the dots, they open its menu', (tester) async {
    await open(tester, '/library/2/all');
    final card = find.byType(BookCard).first;
    final dots = find.descendant(of: card, matching: find.byIcon(Icons.more_vert));
    double opacity() =>
        tester.widget<AnimatedOpacity>(find.ancestor(of: dots, matching: find.byType(AnimatedOpacity)).first).opacity;
    expect(opacity(), 0);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(card));
    await settle(tester);
    expect(opacity(), 1);
    await tester.tap(dots);
    await settle(tester);
    for (final item in ['Herunterladen', 'Konvertieren', 'Metadaten bearbeiten', 'Auf dem Server löschen']) {
      expect(find.text(item), findsOneWidget, reason: item);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('a right click opens the same menu', (tester) async {
    await open(tester, '/library/2/all');
    await tester.tap(find.byType(Cover).first, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await settle(tester);
    expect(find.text('Konvertieren'), findsOneWidget);
  });

  testWidgets('an empty series can be deleted by an admin', (tester) async {
    server = FakeServer();
    for (final book in server.books) {
      if (book.details['series'] == server.allSeries.first) book.details.remove('series');
    }
    await openApp(tester, '/series/1', server: server, size: const Size(1440, 900));
    await tap(tester, find.text('Serie löschen'));
    await tap(tester, find.text('Löschen'));
    expect(server.allSeries.map((s) => s.id), isNot(contains('1')));
  });

  testWidgets('a series with books cannot be deleted', (tester) async {
    await open(tester, '/series/1');
    expect(find.text('Serie löschen'), findsNothing);
  });

  testWidgets('users without admin rights see no administration', (tester) async {
    await open(tester, '/book/1', admin: false);
    expect(find.text('Bearbeiten'), findsNothing);
    expect(find.byTooltip('Auf dem Server löschen'), findsNothing);
    expect(find.text('Benutzer'), findsNothing);
    expect(find.text('Herunterladen'), findsOneWidget);
    await open(tester, '/users', admin: false);
    expect(find.text('Nur für Admins'), findsOneWidget);
  });

  testWidgets('a converted format can be downloaded afterwards', (tester) async {
    final state = await open(tester, '/book/3');
    await tap(tester, find.text('Konvertieren'));
    expect(find.text('Nach EPUB konvertieren'), findsNothing);
    await tap(tester, find.text('Nach PDF konvertieren'));
    expect(server.calls, contains('convert 3 pdf'));
    expect(state.book(3)!.formats.map((f) => f.name), containsAll(['epub', 'pdf']));
    expect(state.book(2)!.formats.map((f) => f.name), contains('pdf'), reason: 'a finished task of the server');
  });

  testWidgets('editing a field locks it, the lock can be opened again', (tester) async {
    await open(tester, '/book/3');
    await tap(tester, find.text('Bearbeiten'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Neuer Titel');
    await tester.enterText(find.widgetWithText(TextFormField, 'Autor'), 'Neuer Autor');
    await settle(tester);
    await tap(tester, find.byTooltip('Autor: gesperrt'));
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('update 3 Neuer Titel [name]'));
    expect(find.text('Neuer Titel'), findsWidgets);
  });

  testWidgets('every field has its lock', (tester) async {
    await open(tester, '/book/3');
    await tap(tester, find.text('Bearbeiten'));
    expect(find.byIcon(Icons.lock_open), findsNWidgets(BookField.values.length));
    expect(find.byTooltip('Serie: nicht gesperrt'), findsOneWidget);
    expect(find.byTooltip('Typ: nicht gesperrt'), findsOneWidget);
  });

  testWidgets('an error of the server is shown and nothing is lost', (tester) async {
    await open(tester, '/book/3');
    await tap(tester, find.text('Bearbeiten'));
    server.failure = Exception('x');
    await tester.enterText(find.widgetWithText(TextFormField, 'Titel'), 'Neuer Titel');
    await tap(tester, find.text('Speichern'));
    expect(find.textContaining('Das hat nicht geklappt'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Neuer Titel'), findsOneWidget);
  });

  testWidgets('a book is deleted on the server after a question', (tester) async {
    final state = await open(tester, '/library/1/all');
    await tester.tap(find.byType(Cover).first, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await settle(tester);
    await tap(tester, find.text('Auf dem Server löschen'));
    expect(server.calls.where((c) => c.startsWith('delete')), isEmpty);
    await tap(tester, find.widgetWithText(FilledButton, 'Auf dem Server löschen'));
    expect(server.calls.where((c) => c.startsWith('delete')), ['delete 1']);
    expect(state.books.length, 8);
  });

  testWidgets('a series shows only its books, in their order', (tester) async {
    await open(tester, '/library/1/series');
    await tap(tester, find.text('Nordlicht').last);
    final cards = tester.widgetList<BookCard>(find.byType(BookCard)).map((c) => c.book.name);
    expect(cards, ['Nordlicht 1', 'Nordlicht 2']);
  });

  testWidgets('the large cover of a book page reads it like the button', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, '/book/1', size: const Size(1440, 1400));
    // named like the button for screen readers
    expect(find.bySemanticsLabel(RegExp(r'[Ll]esen$')), findsWidgets);
    semantics.dispose();
    await tester.tapAt(tester.getCenter(find.descendant(of: find.byType(InkWell), matching: find.byType(AnimatedScale)).first));
    await settle(tester);
    expect(find.byType(ReaderPage), findsOneWidget);
  });

  testWidgets('the page of a book leads to the other volumes', (tester) async {
    await open(tester, '/book/1', size: const Size(1440, 1400));
    expect(find.text('Mehr aus Laternen'), findsOneWidget);
    expect(find.text('Laternen 2'), findsWidgets);
  });

  testWidgets('covers show a bar while reading and a check mark when finished', (tester) async {
    await open(tester, '/series/1');
    expect(find.byType(FinishedMark), findsOneWidget);
    expect(find.byType(ReadingBar), findsOneWidget);
  });

  testWidgets('pinned libraries keep their order after a restart', (tester) async {
    final state = await open(tester, '/libraries');
    expect(state.pinned.map((l) => l.name), ['Light Novels', 'Manga']);
    state.movePinned(state.library(2)!, 0);
    await settle(tester);
    expect(state.pinned.map((l) => l.name), ['Manga', 'Light Novels']);
    final again = AppState(web: false);
    await again.select('home');
    expect(again.pinned.map((l) => l.name), ['Manga', 'Light Novels']);
    await settle(tester);
  });

  testWidgets('pinned libraries can be moved with the mouse', (tester) async {
    final state = await open(tester, '/');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Light Novels').first));
    await settle(tester);
    await mouse.down(tester.getCenter(find.byIcon(Icons.drag_indicator)));
    for (var i = 0; i < 8; i++) {
      await mouse.moveBy(const Offset(0, 8));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await mouse.up();
    await settle(tester);
    expect(state.pinned.map((l) => l.name), ['Manga', 'Light Novels']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('"+" is only inside a library', (tester) async {
    for (final path in ['/', '/libraries', '/settings', '/users', '/tasks']) {
      await open(tester, path);
      expect(find.byIcon(Icons.add), findsNothing, reason: path);
    }
    for (final path in ['/library/2', '/library/2/all', '/library/2/series', '/series/3']) {
      await open(tester, path);
      expect(find.byTooltip('In „Manga“ hochladen'), findsOneWidget, reason: path);
    }
  });

  testWidgets('a library is created with a folder, scanned and removed', (tester) async {
    final state = await open(tester, '/libraries');
    await tap(tester, find.text('Bibliothek erstellen'));
    expect(find.text('.kuebiko'), findsNothing, reason: 'a folder of the server itself');
    await tester.enterText(find.widgetWithText(TextFormField, 'Bibliotheksname'), 'Neu');
    await tap(tester, find.text('Anlegen'));
    expect(find.text('Bitte einen Ordner auswählen.'), findsOneWidget);
    await tap(tester, find.text('new'));
    await tap(tester, find.text('Anlegen'));
    expect(server.calls, contains('createLibrary Neu new'));
    expect(state.pinned.last.name, 'Neu');

    Future<void> choose(String action) async {
      await tap(tester, find.byTooltip('Aktionen für Manga'));
      await tap(tester, find.text(action));
    }

    await choose('Neu scannen');
    expect(server.calls, contains('scan Manga'));
    await choose('Metadaten erneuern');
    expect(server.calls, isNot(contains('renewMetadata Manga')));
    await tap(tester, find.widgetWithText(FilledButton, 'Metadaten erneuern'));
    expect(server.calls, contains('renewMetadata Manga'));
    await choose('Entfernen');
    await tap(tester, find.text('Bibliothek entfernen'));
    expect(server.calls, contains('deleteLibrary Manga'));
    expect(state.library(2), isNull);
  });

  testWidgets('tasks: progress, retry and an uncertain match', (tester) async {
    await open(tester, '/tasks');
    expect(find.text('64 %'), findsOneWidget);
    expect(find.text('no EPUB'), findsOneWidget);
    await tap(tester, find.byTooltip('Erneut versuchen'));
    expect(server.calls, contains('retry b'));
    await tap(tester, find.text('Nordlichter'));
    await tap(tester, find.text('Treffer übernehmen'));
    expect(server.calls, contains('decide r retry 1'));
    expect(find.text('Zu prüfen'), findsNothing);
  });

  testWidgets('users are created, changed and deleted', (tester) async {
    await open(tester, '/users');
    await tap(tester, find.text('Konto erstellen'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'neu');
    await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail'), 'neu@example.org');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Geheim-123');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort wiederholen'), 'Geheim-123');
    await tap(tester, find.text('Anlegen'));
    expect(server.calls, contains('createUser neu neu@example.org [User]'));

    await tap(tester, find.byTooltip('azusa bearbeiten'));
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged, isNull, reason: 'the last admin');
    await tap(tester, find.text('Abbrechen'));

    await tap(tester, find.byTooltip('mika bearbeiten'));
    await tap(tester, find.byType(Switch));
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('updateUser mika [Admin]'));

    await tap(tester, find.byTooltip('neu bearbeiten'));
    await tap(tester, find.text('Benutzer löschen'));
    await tap(tester, find.widgetWithText(FilledButton, 'Benutzer löschen'));
    expect(server.calls, contains('deleteUser neu'));
  });

  testWidgets('devices and profile', (tester) async {
    await open(tester, '/settings/devices');
    expect(find.text('Abmelden'), findsOneWidget, reason: 'not for this device');
    await tap(tester, find.text('Abmelden'));
    expect(server.calls, contains('logoutDevice 2'));

    await open(tester, '/settings/profile');
    await tap(tester, find.text('Speichern'));
    expect(find.text('Dieses Feld wird gebraucht.'), findsOneWidget, reason: 'the current password');
    await tester.enterText(find.widgetWithText(TextFormField, 'Aktuelles Passwort'), 'alt');
    await tap(tester, find.text('Speichern'));
    expect(server.calls, contains('profile azusa azusa@example.org alt'));
  });

  testWidgets('only connections the server was not started with are sent', (tester) async {
    await open(tester, '/settings/connections');
    expect(find.textContaining('Verbunden mit mysql:3306'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Server'), 'other');
    await tap(tester, find.text('Speichern'));
    expect(server.calls.last, 'settings {"redis":"other"}');
  });
}
