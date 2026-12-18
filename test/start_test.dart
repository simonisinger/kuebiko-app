import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/data/app_state.dart';
import 'package:kuebiko_web_client/pages/setup_page.dart';
import 'package:kuebiko_web_client/services/client.dart';

import 'fakes.dart';

/// Setup, login and the choice of a server. Here a real HTTP server answers.
void main() {
  late HttpServer server;
  late AppState state;
  final requests = <(String, dynamic)>[];
  var isSetUp = false;
  var connections = {'mysql': 'environment', 'redis': 'environment'};

  Future<void> answer(HttpRequest request) async {
    final text = await utf8.decodeStream(request);
    final path = request.uri.path;
    requests.add((path, text.isEmpty ? null : jsonDecode(text)));
    final allowed = request.headers.value('authorization') == 'Basic ${base64.encode(utf8.encode('a@example.org:Geheim-123'))}';
    final (code, body) = switch (path) {
      '/v1/status' => (200, {'state': isSetUp ? 'Running' : 'Setup', 'setup': isSetUp, 'connections': connections}),
      '/v1/setup' => (200, {'user': 1}),
      '/v1/api-key' => allowed ? (200, {'token': 'key'}) : (403, {'message': 'False Email or Password is in use'}),
      '/v1/user' => (200, {'user': {'id': 1, 'name': 'azusa', 'email': 'a@example.org', 'role': ['Admin']}}),
      '/v1/library' => (200, {'library': [{'id': 1, 'name': 'Romane', 'path': 'novels'}]}),
      _ => (200, <String, dynamic>{}),
    };
    if (path == '/v1/setup') isSetUp = true;
    request.response
      ..statusCode = code
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await request.response.close();
  }

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  Future<void> start(WidgetTester tester, {required bool web, Size size = const Size(1440, 900)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    HttpOverrides.global = null;
    requests.clear();
    await tester.runAsync(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen(answer);
    });
    // not awaited: the connections close in real time, which the test does not have here
    addTearDown(() {
      server.close(force: true);
    });
    // futures of the services must belong to the real time, like the answers of the server
    await tester.runAsync(resetServices);
    state = AppState(web: web, origin: Uri.parse('http://127.0.0.1:${server.port}/'));
    await tester.pumpWidget(appFor(state, '/'));
    await tester.runAsync(state.start);
    await wait(tester);
  }

  /// Idle connections are closed after three seconds.
  Future<void> finish(WidgetTester tester) => tester.pump(const Duration(seconds: 4));

  Future<void> type(WidgetTester tester, String label, String text) =>
      tester.enterText(find.widgetWithText(TextFormField, label), text);

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tap(tester, finder);
    await wait(tester);
  }

  dynamic sent(String path) => requests.lastWhere((r) => r.$1 == path).$2;

  for (final size in const [Size(1440, 900), Size(360, 740)]) {
    testWidgets('web: setup, login and logout at ${size.width.toInt()} px', (tester) async {
      isSetUp = false;
      connections = {'mysql': 'environment', 'redis': 'environment'};
      await start(tester, web: true, size: size);
      expect(find.byType(SetupPage), findsOneWidget);

      await press(tester, find.text('Weiter'));
      expect(find.text('Dieses Feld wird gebraucht.'), findsOneWidget, reason: 'the token');
      await type(tester, 'Setup-Token', 'abc');
      await press(tester, find.text('Weiter'));
      expect(find.textContaining('bereits verbunden'), findsNWidgets(2));
      await press(tester, find.text('Weiter'));

      await type(tester, 'Name', 'azusa');
      await type(tester, 'E-Mail', 'a@example.org');
      await type(tester, 'Passwort', 'kurz');
      await type(tester, 'Passwort wiederholen', 'kurz');
      await press(tester, find.text('Weiter'));
      expect(find.text('Öffentliche Adresse'), findsNothing, reason: 'the password is too weak');
      await type(tester, 'Passwort', 'Geheim-123');
      await type(tester, 'Passwort wiederholen', 'Geheim-123');
      await press(tester, find.text('Weiter'));
      await press(tester, find.text('Weiter'));
      expect(tester.takeException(), isNull);
      await press(tester, find.text('Kuebiko einrichten').last);

      final setup = sent('/v1/setup');
      expect(setup['admin'], containsPair('email', 'a@example.org'));
      expect(setup['url'], 'http://127.0.0.1:${server.port}');
      expect(setup.containsKey('mysql') || setup.containsKey('redis'), isFalse, reason: 'the server would reject them');

      // now the login of the web app, which knows its server
      expect(find.text('Adresse des Servers'), findsNothing);
      await type(tester, 'E-Mail', 'a@example.org');
      await type(tester, 'Passwort', 'falsch');
      await press(tester, find.widgetWithText(FilledButton, 'Anmelden'));
      expect(find.text('Falsche Anmeldedaten'), findsOneWidget);
      await type(tester, 'Passwort', 'Geheim-123');
      await press(tester, find.widgetWithText(FilledButton, 'Anmelden'));
      expect(state.phase, AppPhase.ready);
      expect(state.libraries.single.name, 'Romane');

      // a reload keeps the login
      final again = AppState(web: true, origin: state.origin);
      await tester.runAsync(() async {
        ClientService.service = ClientService();
        await again.start();
      });
      await wait(tester);
      expect(again.phase, AppPhase.ready);

      await tester.runAsync(() => state.remove(state.clientName!));
      await wait(tester);
      expect(state.phase, AppPhase.signedOut);
      await finish(tester);
    });
  }

  testWidgets('web: the setup asks for missing connections', (tester) async {
    isSetUp = false;
    connections = {'mysql': 'missing', 'redis': 'environment'};
    await start(tester, web: true);
    await type(tester, 'Setup-Token', 'abc');
    await press(tester, find.text('Weiter'));
    await press(tester, find.text('Weiter'));
    expect(find.text('Dieses Feld wird gebraucht.'), findsOneWidget, reason: 'the address of the database');
    await type(tester, 'Server', 'db.example.org');
    await type(tester, 'Passwort', 'geheim');
    await press(tester, find.text('Weiter'));
    await type(tester, 'Name', 'azusa');
    await type(tester, 'E-Mail', 'a@example.org');
    await type(tester, 'Passwort', 'Geheim-123');
    await type(tester, 'Passwort wiederholen', 'Geheim-123');
    await press(tester, find.text('Weiter'));
    await press(tester, find.text('E-Mails versenden'));
    await type(tester, 'SMTP-Server', 'mail.example.org');
    await press(tester, find.text('Weiter'));
    await press(tester, find.text('Kuebiko einrichten').last);
    final setup = sent('/v1/setup');
    expect(setup['mysql'], {
      'host': 'db.example.org', 'port': 3306, 'database': 'kuebiko', 'username': 'kuebiko', 'password': 'geheim', //
    });
    expect(setup['smtp'], containsPair('host', 'mail.example.org'));
    expect(setup.containsKey('redis'), isFalse);
    await finish(tester);
  });

  testWidgets('apps: several servers and providers, no setup', (tester) async {
    isSetUp = true;
    await start(tester, web: false);
    expect(find.text('Serverauswahl'), findsOneWidget);
    for (final provider in ['Kuebiko-Server', 'Lokal', 'J-Novel Club', 'Tiger Translations']) {
      expect(find.text(provider), findsOneWidget);
    }
    await press(tester, find.text('Kuebiko-Server'));
    await type(tester, 'Adresse des Servers', 'http://127.0.0.1:${server.port}');
    await type(tester, 'E-Mail', 'a@example.org');
    await type(tester, 'Passwort', 'Geheim-123');
    await type(tester, 'Name in der Auswahl (optional)', 'Zuhause');
    await press(tester, find.widgetWithText(FilledButton, 'Anmelden'));
    expect(state.clientName, 'Zuhause');
    await press(tester, find.text('Zuhause').first);
    expect(find.text('Serverauswahl'), findsOneWidget, reason: 'another one can be added at any time');
    await press(tester, find.byTooltip('Zuhause entfernen'));
    await press(tester, find.widgetWithText(FilledButton, 'Entfernen'));
    expect(state.clients, isEmpty);
    expect(state.phase, AppPhase.signedOut);
    await finish(tester);
  });
}
