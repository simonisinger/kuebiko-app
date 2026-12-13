import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:kuebiko_client/kuebiko_client.dart';
import '../../unsupported.dart';

import '../http_client.dart';

class JNovelClubBook with UnsupportedBook implements Book {

  final JNovelClubHttpClient _httpClient;

  @override
  final int id;

  @override
  String name;

  final String _coverUrl;

  JNovelClubBook(this.id, this.name, this._coverUrl, this._httpClient);

  @override
  Future<Uint8List> cover({int? maxWidth, int? maxHeight}) async {
    Response res = await _httpClient.get(
      Uri.parse(_coverUrl),
      responseType: ResponseType.bytes
    );
    return res.data;
  }

  @override
  Future<void> delete() {
    // TODO: implement delete
    throw UnimplementedError();
  }

  @override
  Future<KuebikoDownload> download([Formats? format]) {
    // TODO: implement download
    throw UnimplementedError();
  }

  @override
  Future<Progress> getProgress() {
    // TODO: implement getProgress
    throw UnimplementedError();
  }

  @override
  Future<Map> metadata() {
    // TODO: implement metadata
    throw UnimplementedError();
  }

  @override
  Future<void> setProgress(Progress progress) {
    // TODO: implement setProgress
    throw UnimplementedError();
  }
}