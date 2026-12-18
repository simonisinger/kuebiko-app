import 'dart:typed_data';

export 'file_store_io.dart' if (dart.library.js_interop) 'file_store_web.dart';

/// Where downloaded books are kept: files on a device, memory in a browser.
abstract interface class FileStore {
  Future<bool> exists(String name);

  Future<int> length(String name);

  Stream<List<int>> openRead(String name);

  Future<Uint8List> read(String name);

  /// Replaces the file only once [content] has arrived completely.
  Future<void> write(String name, Stream<List<int>> content);

  Future<void> delete(String name);

  /// Creates a folder for the data of a client, where there are folders.
  Future<void> createFolder(String name);
}
