import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show BookMeta;
import 'package:kuebiko_web_client/data/app_state.dart';
import 'package:kuebiko_web_client/services/client.dart';
import 'package:kuebiko_web_client/services/storage/file_store_io.dart';
import 'package:kuebiko_web_client/services/storage/storage.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'fakes.dart';

class _Folder extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  _Folder(this.path);

  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

/// Books without a server, with real files.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  late AppState state;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('kuebiko');
    PathProviderPlatform.instance = _Folder(folder.path);
    await resetServices();
    StorageService.service = StorageService(files: DeviceFileStore());
    await ClientService.service.addLocalClient('Regal');
    state = AppState(web: false);
    await state.added('Regal');
  });

  tearDown(() => folder.delete(recursive: true));

  Future<void> add(int library, String name) async {
    final file = File('test/assets/novel.epub');
    final meta = BookMeta(
      name: name, volNumber: 1, releaseDate: DateTime(2024), author: 'Mio Hanabara', language: 'de', maxPage: 138, //
    );
    final upload = state.library(library)!.source!.upload('$name.epub', meta, file.openRead(), file.lengthSync());
    upload.stream.listen((_) {});
    await upload.book;
    await state.load();
  }

  test('books of two libraries do not overwrite each other', () async {
    await state.addLibrary('Romane', '/Romane');
    await state.addLibrary('Manga', '/Manga');
    await add(1, 'Eins');
    await add(2, 'Zwei');
    expect(state.books.map((b) => b.name), ['Eins.epub', 'Zwei.epub']);
    expect(state.books.map((b) => b.source.id).toSet(), hasLength(2));
    expect(state.recentlyAdded(1).single.name, 'Eins.epub');
    await state.loadDetails(state.inLibrary(1).single);
    expect(state.inLibrary(1).single.author, 'Mio Hanabara');
    expect(state.inLibrary(1).single.isStored, isTrue);
  });

  test('progress is kept on the device', () async {
    await state.addLibrary('Romane', '/Romane');
    await add(1, 'Eins');
    final book = state.books.single;
    await state.savePosition(book, 70, 138);
    await state.load();
    expect(state.continueReading().single.name, 'Eins.epub');
    await state.savePosition(state.books.single, 138, 138);
    await state.load();
    expect(state.finished().single.isFinished, isTrue);
    expect(await state.progress.load(state.books.single.source, 138), 138);
  });

  test('removing the client deletes its files', () async {
    await state.addLibrary('Romane', '/Romane');
    await add(1, 'Eins');
    expect(folder.listSync(recursive: true).whereType<File>(), isNotEmpty);
    await state.remove('Regal');
    expect(folder.listSync(recursive: true).whereType<File>(), isEmpty);
    expect(state.phase, AppPhase.signedOut);
  });

  test('an interrupted download leaves no file', () async {
    final files = DeviceFileStore();
    Stream<List<int>> broken() async* {
      yield [1, 2, 3];
      throw const SocketException('gone');
    }

    await expectLater(files.write('a.epub', broken()), throwsA(isA<SocketException>()));
    expect(await files.exists('a.epub'), isFalse);
    expect(folder.listSync().whereType<File>(), isEmpty);
  });
}
