import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/services/storage/dropped_file.dart';

void main() {
  test('a dragged file is read like a picked one', () async {
    final data = Uint8List.fromList(utf8.encode('EPUB'));
    final file = DroppedFile(XFile.fromData(data, name: 'Frieren 01.epub', path: 'Frieren 01.epub'));
    expect(file.name, 'Frieren 01.epub');
    expect(file.extension, 'epub');
    expect(await file.length(), 4);
    expect(await file.readAsBytes(), data);
    expect(await file.readAsByteStream().expand((b) => b).toList(), data);
  });

  test('on a computer the path is a file', () {
    final path = Platform.isWindows ? r'C:\Bücher\a.cbz' : '/home/holo/Bücher/a.cbz';
    expect(DroppedFile(XFile(path)).uri.scheme, 'file');
  });
}
