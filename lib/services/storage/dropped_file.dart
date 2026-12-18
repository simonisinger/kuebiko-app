import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';

/// A file dragged onto the app (#38), so that the upload takes it like a picked one.
final class DroppedFile extends PlatformFile {
  DroppedFile(this.xFile);

  @override
  final XFile xFile;

  @override
  String get name => xFile.name;

  /// Browsers give a blob: address, the desktop a path.
  @override
  Uri get uri => xFile.path.contains(':/') || xFile.path.startsWith('blob:') ? Uri.parse(xFile.path) : Uri.file(xFile.path);

  @override
  int? lengthSync() => null;

  @override
  Future<int?> length() => xFile.length();

  @override
  Future<Uint8List> readAsBytes() => xFile.readAsBytes();

  @override
  Stream<Uint8List> readAsByteStream() => xFile.openRead();
}
