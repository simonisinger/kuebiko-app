import 'dart:typed_data';

import 'file_store.dart';

class MemoryFileStore implements FileStore {
  final Map<String, Uint8List> _files = {};

  Uint8List _get(String name) => _files[name] ?? (throw StateError('no file $name'));

  @override
  Future<bool> exists(String name) async => _files.containsKey(name);

  @override
  Future<int> length(String name) async => _get(name).length;

  @override
  Stream<List<int>> openRead(String name) => Stream.value(_get(name));

  @override
  Future<Uint8List> read(String name) async => _get(name);

  @override
  Future<void> write(String name, Stream<List<int>> content) async {
    final BytesBuilder builder = BytesBuilder(copy: false);
    await content.forEach(builder.add);
    _files[name] = builder.takeBytes();
  }

  @override
  Future<void> delete(String name) async => _files.remove(name);

  @override
  Future<void> createFolder(String name) async {}
}
