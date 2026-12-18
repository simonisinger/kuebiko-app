import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;
import 'package:version/version.dart';

import '../cache/storage.dart';
import '../services/storage/limited.dart';
import '../services/client.dart';
import '../services/ebook/book_part.dart';
import '../services/reader/reading_progress.dart';
import '../services/storage/storage.dart';
import '../vendors/local/model/client.dart';
import 'browser.dart';
import 'models.dart';

enum AppPhase {
  /// Reading what is stored on this device.
  starting,

  /// The server of the web app has to be set up first.
  setup,

  /// No client is chosen. In the web app that means: log in.
  signedOut,
  ready,
}

/// Everything the pages read, for the client that is chosen at the moment.
class AppState extends ChangeNotifier {
  AppState({this.web = kIsWeb, Uri? origin}) : origin = origin ?? Uri.base;

  static const String _selectedKey = 'design.selectedClient';
  static const String _themeKey = 'design.theme';

  /// The web app belongs to the server it comes from. The apps know several servers and providers.
  final bool web;
  final Uri origin;

  final ReadingProgressService progress = ReadingProgressService();

  ClientService get _clients => ClientService.service;
  StorageService get _storage => StorageService.service;

  AppPhase phase = AppPhase.starting;
  ThemeMode themeMode = ThemeMode.light;

  /// `connections` of the server before the setup: `environment` ones are not asked for.
  Map<String, String?> setupConnections = const {};

  // ---------------------------------------------------------------- start, login, choice of client

  Future<void> start() async {
    themeMode = await storage.read(key: _themeKey) == 'dark' ? ThemeMode.dark : ThemeMode.light;
    await _clients.ready;
    if (web && !await _serverIsReady()) {
      _enter(AppPhase.setup);
      return;
    }
    final names = _clients.clients.keys;
    final stored = await storage.read(key: _selectedKey);
    if (names.contains(stored)) {
      await select(stored!);
    } else if (web && names.isNotEmpty) {
      await select(names.first);
    } else {
      _enter(AppPhase.signedOut);
    }
  }

  /// For the questions before the login, only in the web app.
  api.KuebikoConfig _config() => api.KuebikoConfig(
    appName: 'Official Kuebiko App',
    appVersion: Version(1, 0, 0),
    baseUrl: Uri.parse(origin.origin),
    deviceName: '',
    userAgent: browserUserAgent(),
  );

  Future<bool> _serverIsReady() async {
    try {
      final status = await api.KuebikoClient(_config()).serverStatus();
      setupConnections = status.connections;
      return status.setup ?? status.state == 'Running';
    } catch (_) {
      return true; // the pages tell that the server does not answer
    }
  }

  void _enter(AppPhase next) {
    phase = next;
    notifyListeners();
  }

  Map<String, api.Client> get clients => _clients.clients;
  String? get clientName => _clients.getCurrentLocalName();
  api.Client? get client => _clients.selectedClient;

  Future<void> select(String name) async {
    _clients.selectedClient = _clients.clients[name];
    _clients.selectedLibrary = null;
    await storage.write(key: _selectedKey, value: name);
    _reset();
    _enter(AppPhase.ready);
    await load();
  }

  /// After a client was added by one of the login pages.
  Future<void> added(String name) => select(name);

  Future<void> login({
    required Uri server,
    required String email,
    required String password,
    required String name,
    required String device,
  }) async {
    await _clients.addKuebikoClient(server, device, email, password, name, userAgent: web ? browserUserAgent() : null);
    await added(name);
  }

  /// Forgets a client. A Kuebiko server also forgets this device.
  Future<void> remove(String name) async {
    final removed = _clients.clients[name];
    if (removed is api.KuebikoClient) {
      try {
        await removed.delete();
      } catch (_) {
        // not reachable, or already logged out from another device
      }
    }
    if (removed is LocalClient) {
      // the books are only here; their keys contain the name of the open client
      final open = client;
      _clients.selectedClient = removed;
      await removed.delete();
      _clients.selectedClient = open;
    }
    final current = removed == client;
    await _clients.removeClient(name);
    if (current) {
      _clients.selectedClient = null;
      await storage.delete(key: _selectedKey);
      _reset();
      _enter(AppPhase.signedOut);
    } else {
      notifyListeners();
    }
  }

  Future<void> setup({
    required String token,
    required String name,
    required String email,
    required String password,
    required Uri url,
    required int scanInterval,
    required Connection mysql,
    required Connection redis,
    String anilistToken = '',
    MailSettings? mail,
  }) async {
    await api.setup(
      config: _config(),
      setupToken: token,
      url: url,
      scanInterval: scanInterval,
      adminUsername: name,
      adminEmail: email,
      adminPassword: password,
      mysqlConfig: mysql.toMysql(),
      redisConfig: redis.toRedis(),
      anilistToken: anilistToken.isEmpty ? null : anilistToken,
      smtpConfig: mail?.toConfig(),
    );
    _enter(AppPhase.signedOut);
  }

  Future<void> forgotPassword(Uri? server, String email) => api.KuebikoClient.forgetPassword(
    server == null
        ? _config()
        : api.KuebikoConfig(
            appName: 'Official Kuebiko App',
            appVersion: Version(1, 0, 0),
            baseUrl: server,
            deviceName: '',
          ),
    email,
  );

  // --------------------------------------------------------------------- what this client can do

  bool _has(ClientFeature feature) => client != null && _clients.clientHasFeature(feature);

  api.KuebikoClient? get server => client is api.KuebikoClient ? client as api.KuebikoClient : null;

  bool get isAdmin => server != null && (user?.isAdmin ?? false);
  bool get hasLibraries => _has(ClientFeature.libraries);
  bool get canUpload => _has(ClientFeature.uploadEbooks);
  bool get canConvert => server != null;
  bool get canCreateLibraries => isAdmin || client is LocalClient;

  /// Local libraries have no series.
  bool get hasSeries => _has(ClientFeature.series) && client is! LocalClient;

  // ------------------------------------------------------------------------------------- the lists

  api.User? user;
  bool isLoading = false;
  Object? error;

  List<Library> libraries = [];
  final Map<int, Book> _books = {};
  final Map<int, Series> _series = {};
  List<int> _reading = [];
  List<int> _unread = [];
  List<int> _finished = [];
  List<int> _pinned = [];
  final List<JobInfo> uploads = [];
  List<api.Task> tasks = [];
  List<api.Review> reviews = [];
  int _generation = 0;

  Iterable<Book> get books => _books.values;
  Library? library(int id) => libraries.where((l) => l.id == id).firstOrNull;
  Series? series(int? id) => _series[id];
  Book? book(int id) => _books[id];
  List<Book> inLibrary(int id) => books.where((b) => b.libraryId == id).toList();
  List<Series> seriesOf(int library) =>
      _series.values.where((s) => s.libraryId == library).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  List<Library> get pinned => [for (final id in _pinned) ?library(id)];
  bool isPinned(Library library) => _pinned.contains(library.id);

  List<Book> _list(Iterable<int> ids, int? library) => [
    for (final id in ids)
      if (_books[id] case final book? when library == null || book.libraryId == library) book,
  ];

  List<Book> _ranked(BookSort sort, int? library) => sorted(
    (library == null ? books : inLibrary(library)).where((b) => b.ranks.containsKey(sort)),
    sort,
    descending: true,
  ).take(20).toList();

  List<Book> continueReading([int? library]) => _list(_reading, library);
  List<Book> finished([int? library]) => _list(_finished, library);
  List<Book> suggestions([int? library]) => _list(_unread, library).take(20).toList();
  List<Book> recentlyAdded([int? library]) => _ranked(BookSort.upload, library);
  List<Book> recentlyReleased([int? library]) => _ranked(BookSort.published, library);

  /// The first unread volume after a finished one.
  List<Book> nextVolumes([int? library]) => [
    for (final s in _series.values)
      if (library == null || s.libraryId == library)
        if (s.books case final volumes? when volumes.any((b) => b.isFinished) && !volumes.any((b) => b.isReading))
          ...volumes.where((b) => !b.isFinished).take(1),
  ];

  /// Dates come as places in a list of the server, the newest first.
  static List<Book> sorted(Iterable<Book> books, BookSort sort, {bool descending = false}) {
    const last = 1 << 30;
    int byName(Book a, Book b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());
    int compare(Book a, Book b) {
      final order = switch (sort) {
        BookSort.name => byName(a, b),
        BookSort.number => (a.number ?? a.ranks[sort] ?? last).compareTo(b.number ?? b.ranks[sort] ?? last),
        BookSort.upload || BookSort.published => (b.ranks[sort] ?? last).compareTo(a.ranks[sort] ?? last),
        _ => (a.ranks[sort] ?? last).compareTo(b.ranks[sort] ?? last),
      };
      return order != 0 ? (descending ? -order : order) : byName(a, b);
    }

    return books.toList()..sort(compare);
  }

  List<Book> search(String text) {
    final needle = text.trim().toLowerCase();
    if (needle.isEmpty) return [];
    return books
        .where((b) => b.name.toLowerCase().contains(needle) || b.author.toLowerCase().contains(needle))
        .toList();
  }

  void _reset() {
    _generation++;
    user = null;
    error = null;
    libraries = [];
    _books.clear();
    _series.clear();
    _reading = _unread = _finished = [];
    _pinned = [];
    uploads.clear();
    tasks = [];
    reviews = [];
    _waiting.clear();
  }

  Book _register(api.Book source, Library library) {
    // local libraries count their books themselves
    final id = client is LocalClient ? library.id * 1000000 + source.id : source.id;
    final known = _books[id];
    if (known != null) return known;
    final book = Book(id: id, libraryId: library.id, source: source);
    final extension = source.path?.split('.').last.toLowerCase();
    final format = bookFormats.where((f) => f.name == extension).firstOrNull;
    if (format != null) book.formats.add(format);
    return _books[id] = book;
  }

  Library _libraryOf(api.Book source) => source is api.KuebikoBook
      ? libraries.firstWhere((l) => l.id == source.library.id, orElse: () => libraries.first)
      : libraries.first;

  /// Loads the lists of the chosen client again.
  Future<void> load() async {
    final client = this.client;
    if (client == null) return;
    final generation = ++_generation;
    bool outdated() => generation != _generation;
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      if (client is api.KuebikoClient) await client.cacheController.libraryCache.update();
      final user = await client.currentUser();
      final sources = hasLibraries ? await client.getLibraries() : const <api.Library>[];
      if (outdated()) return;
      this.user = user;
      libraries = hasLibraries
          ? [
              for (final (index, source) in sources.indexed)
                Library(id: client is LocalClient ? index + 1 : source.id, name: source.name, source: source),
            ]
          : [Library(id: 0, name: clientName ?? '', source: null)];
      final keep = {..._books};
      _books.clear();
      await _loadBooks(client, outdated);
      if (outdated()) return;
      // what is known about a book stays valid, only its place in the lists is new
      for (final book in books) {
        if (keep[book.id] case final old?) _copyDetails(old, book);
      }
      await _loadPins();
      notifyListeners();
      await _loadSeries(client, outdated);
      await _loadReading(user, outdated);
      if (outdated()) return;
      isLoading = false;
      notifyListeners();
      await progress.synchronize((id) => books.where((b) => b.source.id == id).firstOrNull?.source);
      unawaited(loadTasks().catchError((_) {}));
      unawaited(_findNextVolumes());
    } catch (error) {
      if (outdated()) return;
      isLoading = false;
      this.error = error;
      notifyListeners();
      if (error is api.InvalidKeyException || error is api.MissingKeyException) {
        // the key was removed on another device
        await remove(clientName!);
      }
    }
  }

  Future<void> _loadBooks(api.Client client, bool Function() outdated) async {
    if (client is LocalClient) {
      for (final library in libraries) {
        final found = await library.source!.books(api.BookSorting.name, api.SortingDirection.asc);
        if (outdated()) return;
        for (final source in found) {
          // the highest number is the newest
          _register(source, library)
            ..ranks[BookSort.upload] = -source.id
            ..formats.add(api.Formats.epub);
        }
      }
      return;
    }
    if (client is! api.KuebikoClient) return; // these load the books with their series
    const newestFirst = {BookSort.upload, BookSort.published};
    final lists = await Future.wait([
      for (final sort in BookSort.values)
        client.getBooks(
          sort.sorting,
          newestFirst.contains(sort) ? api.SortingDirection.desc : api.SortingDirection.asc,
        ),
    ]);
    if (outdated()) return;
    for (final (index, sort) in BookSort.values.indexed) {
      for (final (rank, source) in lists[index].indexed) {
        _register(source, _libraryOf(source)).ranks[sort] = rank;
      }
    }
  }

  Future<void> _loadSeries(api.Client client, bool Function() outdated) async {
    if (!hasSeries) return;
    var next = 1;
    final found = <Series>[];
    for (final library in libraries) {
      final sources = library.source == null ? await client.getAllSeries() : await library.source!.series();
      for (final source in sources) {
        final id = client is api.KuebikoClient ? int.parse(source.id) : next++;
        found.add(Series(id: id, libraryId: library.id, source: source)..books = _series[id]?.books);
      }
    }
    if (outdated()) return;
    _series
      ..clear()
      ..addEntries(found.map((s) => MapEntry(s.id, s)));
  }

  Future<void> _loadReading(api.User user, bool Function() outdated) async {
    final lists = await Future.wait([user.readingBooks(), user.finishedBooks(), user.unreadBooks()]);
    if (outdated()) return;
    List<int> ids(List<api.Book> list) => [
      for (final source in list)
        ?books
            .where((b) => b.source.id == source.id && (client is! LocalClient || b.name == source.name))
            .firstOrNull
            ?.id,
    ];
    // the server lists the books in the order they were opened for the first time
    _reading = ids(lists[0]).reversed.toList();
    _finished = ids(lists[1]).reversed.toList();
    _unread = ids(lists[2]);
    for (final book in books) {
      book
        ..listedAsReading = _reading.contains(book.id)
        ..listedAsFinished = _finished.contains(book.id);
    }
  }

  /// Series are only looked up for the books finished last, each costs two requests.
  Future<void> _findNextVolumes() async {
    if (server == null) return;
    final generation = _generation;
    for (final book in _list(_finished, null).take(8)) {
      try {
        await loadDetails(book);
        if (generation != _generation) return;
        if (_series[book.seriesId] case final series?) await loadBooksOf(series);
      } catch (_) {
        // only a suggestion
      }
    }
    _changed();
  }

  /// Books of a series in the order of the volumes.
  Future<List<Book>> loadBooksOf(Series series, {bool again = false}) async {
    if (series.books != null && !again) return series.books!;
    final sources = await series.source.books(
      client is api.KuebikoClient ? api.BookSorting.number : api.BookSorting.name,
      api.SortingDirection.asc,
    );
    final library = this.library(series.libraryId)!;
    final found = <Book>[];
    for (final (index, source) in sources.indexed) {
      final book = _register(source, library)..seriesId = series.id;
      if (server == null) book.ranks.putIfAbsent(BookSort.number, () => index);
      found.add(book);
    }
    series.books = found;
    _changed();
    return found;
  }

  /// The parts are books themselves, with ids of their own.
  Future<List<Book>> partsOf(Book book) async {
    final source = book.source;
    if (source is! PartedBook) return const [];
    final library = this.library(book.libraryId)!;
    return [for (final part in await source.parts()) _register(part, library)..seriesId = book.seriesId];
  }

  // -------------------------------------------------------------------------- details and covers

  final List<(Book, Completer<void>)> _waiting = [];
  final Map<int, Future<void>> _loadingDetails = {};
  int _running = 0;

  /// Metadata and progress of a book. A page full of covers asks for many at once; a few run at a time.
  Future<void> loadDetails(Book book, {bool again = false}) {
    if (book.hasDetails && !again) return Future.value();
    return _loadingDetails[book.id] ??= () {
      final completer = Completer<void>();
      _waiting.add((book, completer));
      _work();
      // without a block the callback would return, and wait for, this future itself
      return completer.future.whenComplete(() {
        _loadingDetails.remove(book.id);
      });
    }();
  }

  void _work() {
    while (_running < 6 && _waiting.isNotEmpty) {
      final (book, completer) = _waiting.removeAt(0);
      _running++;
      _fetchDetails(book).then(completer.complete, onError: completer.completeError).whenComplete(() {
        _running--;
        _work();
      });
    }
  }

  Future<void> _fetchDetails(Book book) async {
    final data = await book.source.metadata();
    api.Progress? read;
    try {
      read = server == null ? await progress.local(book.source) : await book.source.getProgress();
    } catch (_) {
      // without a position the cover just has no bar
    }
    List<String> list(dynamic value) => value is List
        ? value.map((e) => e.toString()).toList()
        : value == null || value == ''
        ? []
        : value.toString().split(',').map((e) => e.trim()).toList();
    String text(String key) => data[key]?.toString() ?? '';
    book
      ..author = text('author')
      ..number = num.tryParse(text('number_of_volume'))
      ..type = api.BookType.fromValue(data['type'])
      ..publisher = text('publisher')
      ..language = text('language') == 'und' ? '' : text('language')
      ..ageRating = text('age_rating')
      ..description = text('description')
      ..genres = list(data['genre'])
      ..tags = list(data['tag'])
      ..released = DateTime.tryParse(text('release_date'))
      ..locked = {for (final name in list(data['locked'])) ?BookField.of(name)}
      ..seriesId = data['series'] is api.Series ? int.tryParse((data['series'] as api.Series).id) : book.seriesId
      ..page = read?.currentPage ?? 0
      ..maxPage = read?.maxPage ?? 0
      ..isStored = await _storage.ebookIsDownloaded(book.source)
      ..hasDetails = true;
    _changed();
  }

  void _copyDetails(Book from, Book to) {
    to
      ..cover = from.cover
      ..formats = {...from.formats, ...to.formats}
      ..isStored = from.isStored;
    if (!from.hasDetails) return;
    to
      ..hasDetails = true
      ..author = from.author
      ..number = from.number
      ..type = from.type
      ..publisher = from.publisher
      ..language = from.language
      ..ageRating = from.ageRating
      ..description = from.description
      ..genres = from.genres
      ..tags = from.tags
      ..released = from.released
      ..locked = from.locked
      ..seriesId = from.seriesId
      ..page = from.page
      ..maxPage = from.maxPage;
  }

  bool _scheduled = false;

  /// Many details arrive in a row; the pages are only built again once for them.
  void _changed() {
    if (_scheduled) return;
    _scheduled = true;
    Timer(const Duration(milliseconds: 40), () {
      _scheduled = false;
      if (!_disposed) notifyListeners();
    });
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<Uint8List?> coverOf(Book book) => book.cover ??= () async {
    try {
      return server == null ? await _storage.getCover(book.source) : await book.source.cover(maxWidth: 480);
    } catch (_) {
      return null; // the page draws one
    }
  }();

  // ------------------------------------------------------------------------- pins and appearance

  String get _pinKey => 'design.pinned.$clientName';

  Future<void> _loadPins() async {
    final stored = await storage.read(key: _pinKey);
    final ids = stored == null ? null : (jsonDecode(stored) as List).whereType<int>().toList();
    _pinned = ids ?? libraries.take(5).map((l) => l.id).toList();
  }

  void _pinsChanged() {
    notifyListeners();
    storage.write(key: _pinKey, value: jsonEncode(_pinned));
  }

  void togglePin(Library library) {
    if (!_pinned.remove(library.id)) _pinned.add(library.id);
    _pinsChanged();
  }

  /// Moves a library in the side menu to [index] of the list without it.
  void movePinned(Library library, int index) {
    _pinned.remove(library.id);
    _pinned.insert(index.clamp(0, _pinned.length), library.id);
    _pinsChanged();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
    storage.write(key: _themeKey, value: mode == ThemeMode.dark ? 'dark' : 'light');
  }

  // ----------------------------------------------------------------------------- books: read, get

  /// Loads a book onto this device. A format other than EPUB is converted on the server first.
  Stream<double?> store(Book book) async* {
    if (book.isStored || await _storage.ebookIsDownloaded(book.source)) {
      book.isStored = true;
      return;
    }
    if (server != null && !book.formats.contains(api.Formats.epub)) {
      yield null;
      await convert(book, api.Formats.epub);
    }
    yield 0;
    yield* _storage.downloadEbook(book.source);
    book.isStored = true;
    _changed();
  }

  Future<void> removeFromDevice(Book book) async {
    await _storage.deleteEbook(book.source);
    book.isStored = false;
    notifyListeners();
  }

  /// The reader calls this on every page.
  Future<void> savePosition(Book book, int position, int total) async {
    final saved = await progress.save(book.source, position, total, serverMaxPage: server == null ? 0 : book.maxPage);
    book
      ..page = saved.currentPage
      ..maxPage = saved.maxPage
      ..listedAsFinished = false
      ..listedAsReading = false;
    final id = book.id;
    _reading.remove(id);
    _finished.remove(id);
    _unread.remove(id);
    (book.isFinished
            ? _finished
            : book.isReading
            ? _reading
            : _unread)
        .insert(0, id);
    _changed();
  }

  /// Saves the file of a book where the user wants it; a browser puts it into its downloads.
  Future<bool> download(Book book, api.Formats format) async {
    final file = await book.source.download(format);
    final bytes = BytesBuilder(copy: false);
    await file.stream.forEach(bytes.add);
    final saved = await FilePicker.saveFile(
      fileName: file.filename ?? '${book.name}.${format.name}',
      bytes: bytes.takeBytes(),
    );
    return web || saved != null;
  }

  /// Starts a conversion and waits for it.
  Future<void> convert(Book book, api.Formats format) async {
    var conversion = await book.source.startConversion(format);
    unawaited(loadTasks().catchError((_) {}));
    while (conversion.status?.isFinished != true) {
      await Future<void>.delayed(pollInterval);
      conversion = await book.source.conversionStatus(conversion.convertId!);
    }
    if (conversion.status != api.JobStatus.completed) {
      throw ConversionFailed(conversion.error);
    }
    book.formats.add(format);
    unawaited(loadTasks().catchError((_) {}));
    _changed();
  }

  /// Time between two questions about a running job; tests shorten it.
  static Duration pollInterval = const Duration(seconds: 2);

  // --------------------------------------------------------------------------- books: administration

  Future<void> saveMetadata(
    Book book, {
    required String name,
    required String author,
    required int? seriesId,
    required num? number,
    required api.BookType? type,
    required String publisher,
    required String language,
    required String ageRating,
    required String description,
    required List<String> genres,
    required List<String> tags,
    required DateTime? released,
    required Set<BookField> locked,
  }) async {
    await book.source.update(
      name: name,
      author: author,
      series: seriesId,
      numberOfVolume: number,
      type: type,
      publisher: publisher,
      language: language.isEmpty ? null : language,
      ageRating: ageRating,
      description: description,
      genre: genres,
      tag: tags,
      releaseDate: released,
      locked: [for (final field in locked) field.api],
    );
    final oldSeries = book.seriesId;
    await loadDetails(book, again: true);
    for (final id in {oldSeries, book.seriesId}) {
      _series[id]?.books = null;
    }
    notifyListeners();
  }

  Future<void> renewMetadataOf(Book book) async {
    await book.source.renewMetadata();
    await loadTasks();
  }

  /// Deletes a book on the server, or a local one with everything that belongs to it.
  Future<void> deleteBook(Book book) async {
    await book.source.delete();
    if (client is! LocalClient && await _storage.ebookIsDownloaded(book.source)) {
      await _storage.deleteEbook(book.source);
    }
    _books.remove(book.id);
    for (final list in [_reading, _unread, _finished]) {
      list.remove(book.id);
    }
    _series[book.seriesId]?.books?.remove(book);
    notifyListeners();
  }

  /// Only a series without books: the server would delete them with it. Returns whether it is gone.
  Future<bool> deleteSeries(Series series) async {
    if ((await loadBooksOf(series, again: true)).isNotEmpty) return false;
    await series.source.delete();
    _series.remove(series.id);
    notifyListeners();
    return true;
  }

  // --------------------------------------------------------------------------------------- libraries

  Future<void> upload(List<PlatformFile> files, Library library) async {
    final jobs = [for (final file in files) JobInfo(title: file.name, library: library.name)];
    uploads.insertAll(0, jobs);
    notifyListeners();
    // several at once (#45), but not too many: a browser holds every file it sends in memory
    await runLimited([for (final (index, file) in files.indexed) (file, jobs[index])], kIsWeb ? 2 : 3, (item) async {
      final (file, job) = item;
      try {
        final upload = await _storage.uploadEbook(file, library: library.source);
        job.progress = 0;
        upload.stream.listen((percent) {
          job.progress = percent / 100;
          _changed();
        }, onError: (_) {});
        // from here on the import is a task of the server
        await (upload.task ?? upload.book);
        uploads.remove(job);
        unawaited(upload.book.then((_) => load(), onError: (_) => loadTasks()));
      } catch (error) {
        job.error = error.toString();
      }
      notifyListeners();
    });
    unawaited(loadTasks().catchError((_) {}));
  }

  void dismiss(JobInfo upload) {
    uploads.remove(upload);
    notifyListeners();
  }

  Future<List<String>> folders() async =>
      (await client!.getFolderContent()).where((name) => !name.startsWith('.')).toList();

  Future<void> createFolder(String path) => client!.createFolder(path);

  Future<void> addLibrary(String name, String path) async {
    await client!.createLibrary(name, path);
    final known = {for (final library in libraries) library.id};
    await load();
    for (final library in libraries) {
      if (!known.contains(library.id) && !isPinned(library)) togglePin(library);
    }
  }

  Future<void> updateLibrary(Library library, String name, String path) async {
    library.source!
      ..name = name
      ..path = path;
    await library.source!.update();
    library.name = name;
    notifyListeners();
  }

  Future<void> removeLibrary(Library library) async {
    await library.source!.delete();
    _pinned.remove(library.id);
    await load();
  }

  Future<void> scan(Library library) async {
    await library.source!.scan();
    await loadTasks();
  }

  Future<void> renewMetadata(Library library) async {
    await library.source!.renewMetadata();
    await loadTasks();
  }

  // -------------------------------------------------------------------------------- tasks and reviews

  /// The jobs of the server. Finished conversions tell which formats a book has.
  Future<void> loadTasks() async {
    final server = this.server;
    if (server == null) return;
    final generation = _generation;
    final running = tasks.where((t) => t.status?.isActive ?? false).map((t) => t.id).toSet();
    final found = await server.getSettings().tasks(state: api.TaskState.all, limit: 100);
    final open = isAdmin ? await server.getSettings().reviews() : const <api.Review>[];
    if (generation != _generation) return;
    tasks = found;
    reviews = open;
    for (final task in found) {
      if (task.type != api.JobType.convert || task.status != api.JobStatus.completed) continue;
      final format = bookFormats.where((f) => f.name == task.format).firstOrNull;
      if (format != null) _books[task.book]?.formats.add(format);
    }
    notifyListeners();
    // an import or a scan may have brought new books
    final done = found.where((t) => running.contains(t.id) && t.status == api.JobStatus.completed);
    if (done.any((t) => t.type != api.JobType.convert)) {
      for (final book in books) {
        book.hasDetails = false;
      }
      await load();
    }
  }

  List<JobInfo> get jobs => [
    ...uploads,
    for (final task in tasks)
      if (task.status != api.JobStatus.needsReview)
        JobInfo(
          title: _books[task.book]?.name ?? task.filename ?? library(task.library ?? -1)?.name ?? '',
          type: task.type,
          format: task.format,
          status: task.status,
          library: library(task.library ?? -1)?.name,
          progress: task.status == api.JobStatus.running ? (task.progress ?? 0) / 100 : null,
          error: task.error,
          taskId: task.id,
        ),
  ];

  Future<void> retry(JobInfo job) async {
    await server!.getSettings().retryTask(job.taskId!);
    await loadTasks();
  }

  Future<void> decide(api.Review review, {int? candidate, api.PdfMode? pdfMode, bool reject = false}) async {
    await server!.getSettings().decideReview(
      review.id,
      reject ? api.ReviewAction.reject : api.ReviewAction.retry,
      candidate: candidate,
      pdfMode: pdfMode,
    );
    await loadTasks();
  }

  // ------------------------------------------------------------------------- users and settings

  Future<List<api.User>> users() => client!.getUsers();

  Future<void> createUser({
    required String name,
    required String email,
    required String password,
    required bool admin,
  }) => client!.createUser(email, name, password, [admin ? api.User.roleAdmin : api.User.roleUser]);

  Future<void> updateUser(api.User user, {String? name, String? email, String? password, bool? admin}) async {
    if (name != null && name != user.name) user.name = name;
    if (email != null && email != user.email) user.email = email;
    if (password != null && password.isNotEmpty) user.newPassword = password;
    if (admin != null && admin != user.isAdmin) user.roles = [admin ? api.User.roleAdmin : api.User.roleUser];
    await user.adminUpdate();
  }

  Future<void> saveProfile({
    required String name,
    required String email,
    required String anilist,
    required String newPassword,
    required String password,
  }) async {
    final user = await client!.currentUser();
    if (name != user.name) user.name = name;
    if (email != user.email) user.email = email;
    if (anilist != (user.anilistName ?? '')) user.setAnilist(name: anilist);
    if (newPassword.isNotEmpty) user.newPassword = newPassword;
    await user.update(password);
    this.user = user;
    notifyListeners();
  }

  Future<List<api.Device>> devices() => server!.devices();

  bool isThisDevice(api.Device device) => server!.isCurrentDevice(device);

  Future<void> logoutDevice(api.Device device) async => (await client!.currentUser()).tokenDelete(device.id);

  Future<api.ServerSettings> serverSettings() => server!.getSettings().getServerSettings();

  Future<({Connection mysql, Connection redis})> connections() async {
    final settings = await server!.getSettings().get();
    Map map(String key) => settings[key] is Map ? settings[key] as Map : const {};
    return (mysql: Connection.fromJson(map('mysql')), redis: Connection.fromJson(map('redis')));
  }
}

/// A conversion that ended without a file; [reason] is the message of the server.
class ConversionFailed implements Exception {
  ConversionFailed(this.reason);

  final String? reason;

  @override
  String toString() => reason ?? 'ConversionFailed';
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Without rebuilding on changes, for callbacks.
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
