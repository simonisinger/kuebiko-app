import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'file_store.dart';

class DeviceFileStore implements FileStore {
  Future<File> _file(String name) async => File('${(await getApplicationDocumentsDirectory()).path}/$name');

  @override
  Future<bool> exists(String name) async => (await _file(name)).exists();

  @override
  Future<int> length(String name) async => (await _file(name)).length();

  @override
  Stream<List<int>> openRead(String name) async* {
    yield* (await _file(name)).openRead();
  }

  @override
  Future<Uint8List> read(String name) async => (await _file(name)).readAsBytes();

  @override
  Future<void> write(String name, Stream<List<int>> content) async {
    // an interrupted download must not look like a finished one
    final File part = await _file('$name.part');
    try {
      final RandomAccessFile file = await part.open(mode: FileMode.write);
      try {
        await for (final List<int> data in content) {
          await file.writeFrom(data);
        }
      } finally {
        await file.close();
      }
      await part.rename((await _file(name)).path);
    } catch (_) {
      if (await part.exists()) {
        await part.delete();
      }
      rethrow;
    }
  }

  @override
  Future<void> delete(String name) async {
    final File file = await _file(name);
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<void> createFolder(String name) async =>
      Directory('${(await getApplicationDocumentsDirectory()).path}/$name').create(recursive: true);
}

FileStore createFileStore() => DeviceFileStore();
