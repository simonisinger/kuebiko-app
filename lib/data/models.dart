/// What the pages show. These objects wrap those of the client library and are filled step by step:
/// a list only has names, the rest comes when a book gets on the screen.
library;

import 'dart:typed_data';

import 'package:kuebiko_client/kuebiko_client.dart' as api;

enum BookSort {
  name(api.BookSorting.name),
  upload(api.BookSorting.upload),
  published(api.BookSorting.published),
  author(api.BookSorting.author),
  number(api.BookSorting.number);

  const BookSort(this.sorting);
  final api.BookSorting sorting;
}

/// Metadata fields that can be locked, with their names in the API.
enum BookField {
  name('name'),
  author('author'),
  series('series'),
  number('number_of_volume'),
  type('type'),
  language('language'),
  publisher('publisher'),
  releaseDate('release_date'),
  ageRating('age_rating'),
  genre('genre'),
  tag('tag'),
  description('description');

  const BookField(this.api);
  final String api;

  static BookField? of(String name) => values.where((field) => field.api == name).firstOrNull;
}

/// The formats a server can deliver; the others of [api.Formats] are outdated.
const List<api.Formats> bookFormats = [api.Formats.epub, api.Formats.pdf, api.Formats.cbz];

class Library {
  Library({required this.id, required this.name, required this.source});

  final int id;
  String name;

  /// `null` for providers without libraries. They get one that holds all their series.
  final api.Library? source;

  String get path => source?.path ?? '';
}

class Series {
  Series({required this.id, required this.libraryId, required this.source});

  final int id;
  final int libraryId;
  final api.Series source;

  String get name => source.name;
  String get author => source.author ?? '';

  /// In the order of the volumes; `null` until they are loaded.
  List<Book>? books;
}

class Book {
  Book({required this.id, required this.libraryId, required this.source});

  final int id;
  final int libraryId;
  final api.Book source;

  /// Whether the fields below were loaded.
  bool hasDetails = false;

  int? seriesId;
  String author = '';
  num? number;
  api.BookType? type;
  String publisher = '';
  String language = '';
  String ageRating = '';
  String description = '';
  List<String> genres = [];
  List<String> tags = [];
  DateTime? released;
  Set<BookField> locked = {};

  int page = 0;
  int maxPage = 0;

  /// From the lists of the server, known before the page numbers.
  bool listedAsReading = false;
  bool listedAsFinished = false;

  /// Places in the sorted lists of the server.
  final Map<BookSort, int> ranks = {};

  /// Formats that can be downloaded now; the others have to be converted first.
  Set<api.Formats> formats = {};

  /// The file is on this device.
  bool isStored = false;

  Future<Uint8List?>? cover;

  String get name => source.name;

  bool get isFinished => listedAsFinished || (maxPage > 0 && page >= maxPage);
  bool get isReading => !isFinished && (listedAsReading || page > 0);
  double get progress => maxPage == 0 ? 0 : (page / maxPage).clamp(0, 1).toDouble();

  List<api.Formats> get convertible => [
    for (final format in bookFormats)
      if (!formats.contains(format)) format,
  ];
}

/// An import, a scan and so on, or an upload that is still running on this device.
class JobInfo {
  JobInfo({
    required this.title,
    this.type,
    this.format,
    this.status,
    this.progress,
    this.error,
    this.taskId,
    this.library,
  });

  final String title;

  /// `null` for an upload.
  final api.JobType? type;
  final String? format;
  final api.JobStatus? status;
  final String? library;

  /// 0 to 1, `null` while waiting.
  double? progress;
  String? error;
  final String? taskId;

  bool get isDone => status == api.JobStatus.completed;
  bool get hasFailed => error != null || status == api.JobStatus.failed;
}

/// `mysql` or `redis` of the setup and the settings.
class Connection {
  Connection({
    this.host = '',
    required this.port,
    this.database = '',
    this.username = '',
    this.password = '',
    this.fromEnvironment = false,
  });

  factory Connection.mysql() => Connection(port: 3306, database: 'kuebiko', username: 'kuebiko');

  factory Connection.redis() => Connection(port: 6379, database: '0');

  factory Connection.fromJson(Map json) => Connection(
    host: json['host']?.toString() ?? '',
    port: int.tryParse('${json['port']}') ?? 0,
    database: json['database']?.toString() ?? '',
    username: json['username']?.toString() ?? '',
    password: json['password']?.toString() ?? '',
    fromEnvironment: json['source'] == 'environment',
  );

  String host;
  int port;
  String database;
  String username;
  String password;

  /// The server was started with it, so it cannot be changed through the API.
  final bool fromEnvironment;

  api.MysqlConfig? toMysql() => fromEnvironment
      ? null
      : api.MysqlConfig(host: host, port: port, username: username, password: password, database: database);

  api.RedisConfig? toRedis() => fromEnvironment
      ? null
      : api.RedisConfig(host: host, port: port, password: password, database: int.tryParse(database) ?? 0);
}

class MailSettings {
  MailSettings({
    this.host = '',
    this.port = 587,
    this.username = '',
    this.password = '',
    this.encryption = api.SmtpEncryption.starttls,
    this.from = '',
  });

  factory MailSettings.of(api.SmtpConfig config) => MailSettings(
    host: config.hostName,
    port: config.port,
    username: config.username,
    password: config.password ?? '',
    encryption: config.encryptionType,
    from: config.fromAddress ?? '',
  );

  String host;
  int port;
  String username;
  String password;
  api.SmtpEncryption encryption;
  String from;

  api.SmtpConfig toConfig() => api.SmtpConfig(
    host: Uri.parse(host),
    port: port,
    username: username,
    password: password,
    encryption: encryption.value,
    fromAddress: from.isEmpty ? null : from,
  );
}
