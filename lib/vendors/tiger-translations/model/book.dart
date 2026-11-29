import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:kuebiko_client/kuebiko_client.dart';

import '../../../services/ebook/book_part.dart';
import '../../../services/ebook/html_reader.dart';
import '../http_client.dart';
import 'chapter.dart';
import 'content_loader.dart';
import 'part.dart';
import 'series.dart';

/// tiger translations has no volumes, so a book is a fixed sized bundle of chapters.
/// every chapter can also be read on its own as [TigerTranslationsPart]
class TigerTranslationsBook implements HtmlBook, PartedBook {
  final TigerTranslationsHttpClient _httpClient;
  final TigerTranslationsContentLoader _contentLoader;
  final TigerTranslationsSeries series;
  final List<TigerTranslationsChapter> chapters;
  final String? _coverUrl;
  late final List<BookPart> _parts = [
    for (int i = 0; i < chapters.length; i++)
      TigerTranslationsPart(this, chapters[i], i + 1, _contentLoader)
  ];

  @override
  final int id;

  @override
  String name;

  TigerTranslationsBook(this.id, this.name, this.series, this.chapters, this._coverUrl, this._httpClient)
      : _contentLoader = TigerTranslationsContentLoader(_httpClient);

  @override
  Future<List<BookPart>> parts() async => _parts;

  @override
  Future<String> convert(Formats format) {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<String> convertStatus(String convertId) {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<Uint8List> cover() async {
    if (_coverUrl == null) {
      throw Exception('book $id has no cover');
    }
    Response res = await _httpClient.get(Uri.parse(_coverUrl), responseType: ResponseType.bytes);
    return Uint8List.fromList(res.data);
  }

  @override
  Future<void> delete() {
    // no support
    throw UnimplementedError();
  }

  /// the book is always delivered as html document for the [HtmlReader], independent of the format
  @override
  Future<KuebikoDownload> download(Formats format) => _contentLoader.download(chapters);

  @override
  Future<Progress> getProgress() {
    // progress is only saved locally
    throw UnimplementedError();
  }

  @override
  Future<Map> metadata() async => {
    'name': name,
    'author': series.author,
    'description': series.description,
    'series': series.name,
    'number_of_volume': null,
    'publisher': series.publisher,
    'language': series.language,
    'genre': null,
    'tag': null,
    'age_rating': null,
    'release_date': chapters.isEmpty ? null : chapters.first.date.toIso8601String(),
    'type': series.type
  };

  @override
  void renewMetadata() {
    // no support
  }

  @override
  Future<void> setProgress(Progress progress) async {
    // progress is only saved locally
  }
}
