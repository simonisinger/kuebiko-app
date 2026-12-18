import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_client/kuebiko_client.dart';
import 'package:kuebiko_web_client/cache/storage.dart';
import 'package:kuebiko_web_client/data/app_state.dart';
import 'package:kuebiko_web_client/main.dart';
import 'package:kuebiko_web_client/services/client.dart';
import 'package:kuebiko_web_client/services/storage/memory_file_store.dart';
import 'package:kuebiko_web_client/services/storage/storage.dart';
import 'package:version/version.dart';

/// A Kuebiko server in memory. It records what the app sends in [calls].
class FakeServer extends KuebikoClient {
  FakeServer({this.admin = true})
    : super(
        KuebikoConfig(
          appName: 'Test',
          appVersion: Version(1, 0, 0),
          baseUrl: Uri.parse('https://books.example.org'),
          deviceName: 'test',
        ),
      ) {
    libraries = [FakeLibrary(this, 1, 'Light Novels', 'novels'), FakeLibrary(this, 2, 'Manga', 'manga')];
    for (final (index, (name, author, volumes, library, type)) in const [
      ('Laternen', 'Mio Hanabara', 4, 0, BookType.lightNovel),
      ('Nordlicht', 'Jonna Falk', 2, 0, BookType.lightNovel),
      ('Kupferkatze', 'Tsubaki Oda', 3, 1, BookType.manga),
    ].indexed) {
      final series = FakeSeries(this, '${index + 1}', name, author, libraries[library]);
      allSeries.add(series);
      for (var volume = 1; volume <= volumes; volume++) {
        books.add(
          FakeBook(this, books.length + 1, '$name $volume', libraries[library])
            ..details.addAll({
              'author': author,
              'series': series,
              'number_of_volume': volume,
              'type': type.value,
              'language': 'de',
              'release_date': '2024-0$volume-01',
              'genre': ['Fantasy'],
              'locked': <String>[],
            }),
        );
      }
    }
    books[0].page = 100; // finished
    books[2].page = 42; // being read
  }

  final bool admin;
  late final List<FakeLibrary> libraries;
  final List<FakeSeries> allSeries = [];
  final List<FakeBook> books = [];
  final List<String> calls = [];
  late final List<User> accounts = [
    FakeUser(this, 1, 'azusa', 'azusa@example.org', [admin ? User.roleAdmin : User.roleUser]),
    FakeUser(this, 2, 'mika', 'mika@example.org', [User.roleUser]),
  ];
  late final FakeSettings settings = FakeSettings(this);

  /// Set to let every request that changes something fail.
  Object? failure;

  void call(String text) {
    if (failure != null) throw failure!;
    calls.add(text);
  }

  @override
  CacheController get cacheController => FakeCaches(this);

  @override
  Settings getSettings() => settings;

  @override
  Future<List<Library>> getLibraries() async => libraries;

  @override
  Future<List<Book>> getBooks(BookSorting sorting, SortingDirection direction) async =>
      direction == SortingDirection.desc ? books.reversed.toList() : [...books];

  @override
  Future<List<Series>> getAllSeries() async => allSeries;

  @override
  Future<User> currentUser() async => accounts.first;

  @override
  Future<List<User>> getUsers() async => accounts;

  @override
  Future<User> createUser(String email, String name, String password, List<String> role, [String? a, String? b]) async {
    call('createUser $name $email $role');
    final user = FakeUser(this, accounts.length + 1, name, email, role);
    accounts.add(user);
    return user;
  }

  @override
  Future<List<String>> getFolderContent([String? path]) async => ['.kuebiko', 'novels', 'manga', 'new'];

  @override
  Future<Library> createLibrary(String name, String path) async {
    call('createLibrary $name $path');
    final library = FakeLibrary(this, libraries.length + 1, name, path);
    libraries.add(library);
    return library;
  }

  @override
  Future<List<Device>> devices() async => [
    Device(id: 1, client: getConfig().userAgent, created: DateTime(2026, 12)),
    Device(id: 2, client: 'Old phone', created: DateTime(2026, 6)),
  ];

  @override
  Future<void> delete() async => call('logout');
}

class FakeCaches implements CacheController {
  FakeCaches(this.server);

  final FakeServer server;

  @override
  LibraryCache get libraryCache => _LibraryCache(server);

  @override
  SeriesCache get seriesCache => throw UnimplementedError();
}

class _LibraryCache implements LibraryCache {
  _LibraryCache(this.server);

  final FakeServer server;

  @override
  List<Library> getAll() => server.libraries;

  @override
  Future<Library> getById(String id) async => server.libraries.firstWhere((l) => '${l.id}' == id);

  @override
  Future<void> update() async {}
}

class FakeLibrary extends KuebikoLibrary {
  FakeLibrary(this.server, int id, String name, String path) : super(id, name, path, FakeCaches(server), server.client);

  final FakeServer server;

  Task _task(JobType type) => Task(id: '$type', type: type, status: JobStatus.waiting, library: id);

  @override
  Future<List<Series>> series() async => server.allSeries.where((s) => s.library == this).toList();

  @override
  Future<Task> scan() async {
    server.call('scan $name');
    return _task(JobType.scan);
  }

  @override
  Future<Task> renewMetadata() async {
    server.call('renewMetadata $name');
    return _task(JobType.metadataRefresh);
  }

  @override
  Future<void> update() async => server.call('updateLibrary $name $path');

  @override
  Future<void> delete() async {
    server.call('deleteLibrary $name');
    server.libraries.remove(this);
    server.books.removeWhere((b) => b.library == this);
    server.allSeries.removeWhere((s) => s.library == this);
  }
}

class FakeSeries extends KuebikoSeries {
  FakeSeries(this.server, String id, String name, String author, this.library)
    : super(id, name, author, '', null, '', 'de', '', null, '', [], FakeCaches(server), server.client);

  final FakeServer server;
  final FakeLibrary library;

  @override
  Future<List<Book>> books(BookSorting sorting, SortingDirection direction) async =>
      server.books.where((b) => b.details['series'] == this).toList();

  @override
  Future<void> delete() async => server.allSeries.remove(this);
}

class FakeBook extends KuebikoBook {
  FakeBook(this.server, int id, String name, Library library)
    : super(id, library, name, FakeCaches(server), server.client, path: '${library.path}/$name.epub');

  final FakeServer server;
  final Map<String, dynamic> details = {};
  int page = 0;

  @override
  Future<Map> metadata() async => {'name': name, ...details};

  @override
  Future<Progress> getProgress() async => Progress(currentPage: page, maxPage: 100);

  @override
  Future<void> setProgress(Progress progress) async {
    server.call('progress $id ${progress.currentPage}');
    page = progress.currentPage;
  }

  @override
  Future<Uint8List> cover({int? maxWidth, int? maxHeight}) async => throw FileNotFoundException();

  @override
  Future<KuebikoDownload> download([Formats? format]) async {
    server.call('download $id ${format?.name}');
    final bytes = File('test/assets/novel.epub').readAsBytesSync();
    return KuebikoDownload(stream: Stream.value(bytes), length: bytes.length, filename: '$name.epub');
  }

  @override
  Future<Conversion> startConversion(Formats format) async {
    server.call('convert $id ${format.name}');
    return Conversion(convertId: 'c', status: JobStatus.completed, format: format.name, downloadUrl: Uri());
  }

  @override
  Future<void> update({
    String? name,
    String? author,
    int? series,
    num? numberOfVolume,
    String? publisher,
    String? language,
    List<String>? genre,
    List<String>? tag,
    String? description,
    String? ageRating,
    DateTime? releaseDate,
    BookType? type,
    List<String>? locked,
  }) async {
    server.call('update $id $name $locked');
    this.name = name ?? this.name;
    details.addAll({'author': author, 'number_of_volume': numberOfVolume, 'locked': locked});
  }

  @override
  Future<void> delete() async {
    server.call('delete $id');
    server.books.remove(this);
  }
}

class FakeUser extends KuebikoUser {
  FakeUser(this.server, int id, String name, String email, List<String> roles)
    : super(id, name, email, roles, server.client, FakeCaches(server));

  final FakeServer server;

  @override
  Future<List<Book>> readingBooks() async => server.books.where((b) => b.page > 0 && b.page < 100).toList();

  @override
  Future<List<Book>> finishedBooks() async => server.books.where((b) => b.page >= 100).toList();

  @override
  Future<List<Book>> unreadBooks() async => server.books.where((b) => b.page == 0).toList();

  @override
  Future<void> adminUpdate() async => server.call('updateUser $name $roles');

  @override
  Future<void> adminDelete() async {
    server.call('deleteUser $name');
    server.accounts.remove(this);
  }

  @override
  Future<void> update(String password) async => server.call('profile $name $email $password');

  @override
  Future<void> tokenDelete(int tokenId) async => server.call('logoutDevice $tokenId');
}

class FakeSettings extends Settings {
  FakeSettings(this.server) : super(server.client);

  final FakeServer server;
  List<Task> jobs = [
    Task(id: 'a', type: JobType.import, status: JobStatus.running, progress: 64, filename: 'new.epub', library: 1),
    Task(id: 'b', type: JobType.import, status: JobStatus.failed, filename: 'broken.epub', library: 1, error: 'no EPUB'),
    Task(id: 'c', type: JobType.convert, status: JobStatus.completed, format: 'pdf', book: 2, library: 1),
  ];
  List<Review> open = [
    Review(
      reason: 'metadata',
      task: Task(
        id: 'r',
        type: JobType.import,
        status: JobStatus.needsReview,
        filename: 'nordlicht_final.epub',
        library: 1,
        result: {
          'candidates': [
            {'title': 'Nordlicht 3', 'author': 'Jonna Falk', 'source': 'anilist', 'score': .78},
            {'series': 'Nordlichter', 'author': 'Pia Sander', 'source': 'google_books', 'score': .61},
          ],
        },
      ),
    ),
  ];

  @override
  Future<List<Task>> tasks({TaskState state = TaskState.active, JobType? type, int? limit}) async => jobs;

  @override
  Future<Task> retryTask(String id) async {
    server.call('retry $id');
    return jobs.first;
  }

  @override
  Future<List<Review>> reviews({JobType? type}) async => open;

  @override
  Future<Task> decideReview(
    String id,
    ReviewAction action, {
    PdfMode? pdfMode,
    int? candidate,
    String? comment,
    BookHints? meta,
  }) async {
    server.call('decide $id ${action.name} $candidate');
    open = [];
    return jobs.first;
  }

  @override
  Future<ServerSettings> getServerSettings() async => ServerSettings(
    url: Uri.parse('https://books.example.org'),
    scanInterval: 900,
    providerOrder: MetadataProvider.values,
    matchThreshold: .85,
    metadataReview: true,
    keepOriginal: true,
    conversionTtl: 604800,
  );

  @override
  Future<Map<String, dynamic>> get() async => {
    'mysql': {'host': 'mysql', 'port': 3306, 'source': 'environment'},
    'redis': {'host': 'redis', 'port': 6379, 'database': 0, 'source': 'api'},
  };

  @override
  Future<ServerSettings> update({
    Uri? url,
    SmtpConfig? smtpConfig,
    int? scanInterval,
    String? anilistToken,
    String? googleBooksKey,
    List<MetadataProvider>? providerOrder,
    double? matchThreshold,
    bool? metadataReview,
    bool? keepOriginal,
    int? conversionTtl,
    MysqlConfig? mysqlConfig,
    RedisConfig? redisConfig,
  }) async {
    final sent = {'scan': ?scanInterval, 'redis': ?redisConfig?.host, 'mysql': ?mysqlConfig?.host};
    server.call('settings ${jsonEncode(sent)}');
    return getServerSettings();
  }
}

/// Fresh services without any data of another test.
Future<void> resetServices([Map<String, String> stored = const {}]) async {
  FlutterSecureStorage.setMockInitialValues({...stored});
  await setupSettings();
  initServices();
  ClientService.service = ClientService();
  await ClientService.service.ready;
  StorageService.service = StorageService(files: MemoryFileStore());
}

/// The app with [server] as its only client, or without any.
Future<AppState> openApp(
  WidgetTester tester,
  String path, {
  FakeServer? server,
  bool web = false,
  Size size = const Size(1440, 900),
  Locale locale = const Locale('de'),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SizedBox());
  await resetServices();
  final state = AppState(web: web, origin: Uri.parse('https://books.example.org/'));
  if (server == null) {
    state.phase = AppPhase.signedOut;
  } else {
    ClientService.service.clients['home'] = server;
    await state.select('home');
  }
  await tester.pumpWidget(appFor(state, path, locale: locale));
  await settle(tester);
  return state;
}

Widget appFor(AppState state, String path, {Locale locale = const Locale('de')}) =>
    KuebikoApp(key: UniqueKey(), state: state, initialLocation: path, locale: locale);

/// Like `pumpAndSettle`, but also for pages that ask the server again every few seconds.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}
