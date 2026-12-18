import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:epubx_kuebiko/epubx_kuebiko.dart' as epubx;
import 'package:file_picker/file_picker.dart';
import 'package:kuebiko_client/kuebiko_client.dart';
import 'package:kuebiko_web_client/exceptions/io/ebook_read.dart';
import 'package:kuebiko_web_client/vendors/local/model/book.dart';
import 'package:kuebiko_web_client/vendors/local/model/client.dart';
import '../../cache/storage.dart';
import '../../services/client.dart';
import '../../services/ebook/ebook.dart';
import 'package:path_provider/path_provider.dart';

import 'file_store.dart';
import '../ebook/cover.dart';
import '../ebook/epub_reader.dart';
import '../ebook/html_reader.dart';
import '../ebook/open_epub.dart';
import '../ebook/reader_interface.dart';

class StorageService {
  static StorageService service = StorageService();

  String get librariesCacheKey => 'libraries.${ClientService.service.getCurrentLocalName()}';
  String get libraryEbookCacheKey => 'libraries.${ClientService.service.getCurrentLocalName()}.${ClientService.service.selectedLibrary!.name}.ebooks';
  String libraryEbookMetadataCacheKey(Book book) => 'libraries.${ClientService.service.getCurrentLocalName()}.${ClientService.service.selectedLibrary!.name}.${book.id}.metadata';

  /// Downloaded books; a device keeps them as files, a browser only while the page is open.
  final FileStore files;

  StorageService({FileStore? files}) : files = files ?? createFileStore();

  String fileName(Book book) {
    String localName = ClientService.service.getCurrentLocalName()!;
    String extension = book is HtmlBook ? 'html' : 'epub';
    return '$localName-${book.id}.$extension';
  }

  /// Path of the file on a device, for the books of local libraries.
  Future<String> generatePath(Book book) async {
    Directory baseDirectory = await getApplicationDocumentsDirectory();
    return '${baseDirectory.path}/${fileName(book)}';
  }

  Future<bool> ebookIsDownloaded(Book book) => files.exists(fileName(book));

  Future<void> deleteEbook(Book book) => files.delete(fileName(book));

  /// A Kuebiko server reads the metadata of every format itself, so there a file this app cannot
  /// read is uploaded, too.
  Future<KuebikoUpload> uploadEbook(PlatformFile file, {Library? library}) async {
    final Library target = library ?? ClientService.service.selectedLibrary!;
    int? size = await file.length();
    if (size == null) {
      throw EbookReadException();
    }
    ({BookMeta meta, BookHints hints})? parsed;
    if (file.name.toLowerCase().endsWith('.epub')) {
      try {
        parsed = await EbookService.parseEpubMeta(file.name, file.readAsByteStream(), size);
      } catch (_) {
        // handled below
      }
    }
    if (target is KuebikoLibrary) {
      return target.upload(file.name, null, file.readAsByteStream(), size, hints: parsed?.hints);
    }
    if (parsed == null) {
      throw EbookReadException();
    }
    return target.upload(file.name, parsed.meta, file.readAsByteStream(), size);
  }

  Future<void> writeEbookMetadataCache(Book book, Map<String, dynamic> metadata) async {
    if (ClientService.service.clientHasFeature(ClientFeature.ebookMetadataCache)) {
      await storage.write(
          key: libraryEbookMetadataCacheKey(book),
          value: jsonEncode(metadata)
      );
    }
  }

  Future<Map<String, dynamic>> readEbookMetadataCache(Book book) async {
    String? rawData = await storage.read(key:libraryEbookMetadataCacheKey(book));
    if (rawData == null) {
      throw Exception('no metadata cache for book with id ${book.id}');
    }
    return jsonDecode(rawData);
  }

  Future<List<Book>> readLibraryEbookCache() async {
    String? rawData = await storage.read(key: libraryEbookCacheKey);
    if (rawData == null) {
      throw Exception('no ebook cache for the library ${ClientService.service.selectedLibrary!.name}');
    }
    List listRaw = jsonDecode(rawData);

    return listRaw.map((rawBook) {
      switch(ClientService.service.selectedClient) {
        case KuebikoClient client:
          return KuebikoBook(
              rawBook['id'],
              ClientService.service.selectedLibrary!,
              rawBook['name'],
              client.cacheController,
              client.client
          );
        case LocalClient _:
          return LocalBook(rawBook['name'], ClientService.service.selectedLibrary!, rawBook['id']);
      }
      throw Exception('unsupported');
    }).toList();
  }

  Future<void> writeLibraryEbookCache(List<Book> books) async {
    if (ClientService.service.clientHasFeature(ClientFeature.ebooksCache)) {
      await storage.write(
          key: libraryEbookCacheKey,
          value: jsonEncode(
              books.map((book) => {
                'id': book.id,
                'name': book.name
              }).toList()
          )
      );
    }
  }

  Future<void> writeLibrariesCache(List<Library> libraries) async {
    if (ClientService.service.clientHasFeature(ClientFeature.librariesCache)) {
      await storage.write(
          key: librariesCacheKey,
          value: jsonEncode(
              libraries.map((library) => {
                'id': library.id,
                'name': library.name
              }).toList()
          )
      );
    }
  }

  /// Loads a book onto this device and reports the progress from 0 to 1.
  Stream<double> downloadEbook(Book book) {
    final StreamController<double> progress = StreamController();

    Future<void> load() async {
      if (await ebookIsDownloaded(book)) {
        throw Exception('ebook already exists');
      }
      final KuebikoDownload download = await book.download(Formats.epub);
      int lengthCounter = 0;
      await files.write(fileName(book), download.stream.map((data) {
        lengthCounter += data.length;
        if (download.length > 0) {
          progress.add((lengthCounter / download.length).clamp(0.0, 1.0));
        }
        return data;
      }));
      progress.add(1);
    }

    progress.onListen = () => load().catchError(progress.addError).whenComplete(progress.close);
    return progress.stream;
  }

  Future<Uint8List> getCover(Book book) async {
    Uint8List? localBookCover;
    if (book is! HtmlBook && await ebookIsDownloaded(book)) {
      localBookCover = await coverOf(await _getRawEpubObject(book));
    }

    return localBookCover ?? await book.cover();
  }

  Future<epubx.EpubBookRef> _getRawEpubObject(Book book) async {
    if (!(await ebookIsDownloaded(book))) {
      throw Exception('ebook file doesnt exists');
    }
    return await openEpub(
        files.openRead(fileName(book)),
        await files.length(fileName(book))
    );
  }

  Future<Reader> getEbookReader(Book book) async {
    if (book is HtmlBook) {
      return HtmlReader(utf8.decode(await files.read(fileName(book))));
    }
    return EpubReader.fromEpubBookRef(await _getRawEpubObject(book));
  }
}