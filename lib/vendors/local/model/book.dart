import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:get_it/get_it.dart';
import 'package:kuebiko_client/kuebiko_client.dart';
import 'package:kuebiko_web_client/services/reader/reader_cache.dart';
import 'package:kuebiko_web_client/cache/storage.dart';
import 'package:kuebiko_web_client/pages/reader/progress_mixin.dart';
import 'package:kuebiko_web_client/services/storage/storage.dart';
import 'package:kuebiko_web_client/vendors/local/model/library.dart';

import '../../../services/client.dart';

class LocalBook implements Book {
  LocalBook(this.name, this.library, this.id);

  String get metadataKey => 'local.${ClientService.service.getCurrentLocalName()}.${library.name}.$id';

  @override
  final int id;

  @override
  String name;
  final Library library;

  @override
  Future<String> convert(Formats format) {
    // no need at them moment
    throw UnimplementedError();
  }

  @override
  Future<String> convertStatus(String convertId) {
    // no need at the moment
    throw UnimplementedError();
  }

  @override
  Future<Uint8List> cover({int? maxHeight, int? maxWidth}) {
    // TODO: implement cover
    throw UnimplementedError();
  }

  @override
  Future<void> delete() async {
    LocalLibrary localLibrary = library as LocalLibrary;
    // clean up all stored data first, so a missing file can't leave orphaned entries behind
    await storage.delete(key: metadataKey);
    await storage.delete(key: ProgressMixin.getLocalStorageKey(this));
    await GetIt.instance.get<ReaderCacheService>().remove(this);

    Map<String, dynamic> dataRaw = jsonDecode(await storage.read(key: localLibrary.ebookListKey) ?? '{}');
    if (dataRaw.remove(id.toString()) != null) {
      await storage.write(key: localLibrary.ebookListKey, value: jsonEncode(dataRaw));
    }

    File file = File(await StorageService.service.generatePath(this));
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<KuebikoDownload> download([Formats? format]) {
    // wont be implemented
    throw UnimplementedError();
  }

  @override
  Future<Progress> getProgress() {
    // dont implement this to prevent doubled data saving
    throw UnimplementedError();
  }

  @override
  Future<Map> metadata() async {
    String? data = await storage.read(key: metadataKey);
    if (data != null) {
      return jsonDecode(data);
    } else {
      return {
        'name': name,
        'author': 'Unknown Author',
        'description': '',
        'series': null,
        'number_of_volume': null,
        'publisher': null,
        'language': 'und',
        'genre': null,
        'tag': null,
        'age_rating': null,
        "release_date": null,
        "type": null
      };
    }
  }

  @override
  Future<Task> renewMetadata() {
    throw UnimplementedError();
  }

  @override
  Future<void> setProgress(Progress progress) {
    // dont implement this to prevent doubled data saving
    throw UnimplementedError();
  }

  @override
  Future<Conversion> conversionStatus(String convertId) {
    // wont be implemented
    throw UnimplementedError();
  }

  @override
  String? get path => throw UnimplementedError();

  @override
  Future<Conversion> startConversion(Formats format) {
    // wont be implemented
    throw UnimplementedError();
  }

  @override
  Future<void> update({String? name, String? author, int? series, num? numberOfVolume, String? publisher, String? language, List<String>? genre, List<String>? tag, String? description, String? ageRating, DateTime? releaseDate, BookType? type, List<String>? locked}) {
    // wont be implemented
    throw UnimplementedError();
  }
}