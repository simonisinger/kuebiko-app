import 'dart:typed_data';

import 'package:kuebiko_client/kuebiko_client.dart';

import '../../../services/ebook/book_part.dart';
import '../../../services/ebook/html_reader.dart';
import 'book.dart';
import 'chapter.dart';
import 'content_loader.dart';

/// a single chapter of a [TigerTranslationsBook], which can be read on its own
class TigerTranslationsPart implements BookPart, HtmlBook {
  final TigerTranslationsBook book;
  final TigerTranslationsChapter chapter;
  final TigerTranslationsContentLoader _contentLoader;

  @override
  final int number;

  @override
  String name;

  TigerTranslationsPart(this.book, this.chapter, this.number, this._contentLoader) : name = chapter.title;

  /// book ids are positive, so the negative wordpress id is unique per client.
  /// posts and pages share the same id space in wordpress.
  @override
  int get id => -chapter.id;

  @override
  DateTime get releaseDate => chapter.date;

  @override
  Future<Uint8List> cover() => book.cover();

  /// the part is always delivered as html document for the [HtmlReader], independent of the format
  @override
  Future<KuebikoDownload> download(Formats format) => _contentLoader.download([chapter]);

  @override
  Future<Map> metadata() async => {
    ...await book.metadata(),
    'name': name,
    'release_date': chapter.date.toIso8601String(),
  };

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
  Future<void> delete() {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<Progress> getProgress() {
    // progress is only saved locally
    throw UnimplementedError();
  }

  @override
  void renewMetadata() {
    // no support
  }

  @override
  Future<void> setProgress(Progress progress) async {
    // progress is only saved locally
  }
}
