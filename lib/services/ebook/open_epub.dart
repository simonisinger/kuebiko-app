// The library opens no book without a usable table of contents, so its steps are called one by one here.
// ignore_for_file: implementation_imports
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:epubx_kuebiko/epubx_kuebiko.dart';
import 'package:epubx_kuebiko/src/readers/content_reader.dart';
import 'package:epubx_kuebiko/src/readers/navigation_reader.dart';
import 'package:epubx_kuebiko/src/readers/package_reader.dart';
import 'package:epubx_kuebiko/src/readers/root_file_path_reader.dart';
import 'package:epubx_kuebiko/src/ref_entities/epub_content_file_ref.dart';
import 'package:epubx_kuebiko/src/ref_entities/epub_content_ref.dart';
import 'package:epubx_kuebiko/src/utils/zip_path_utils.dart';
import 'package:path/path.dart' as p;

/// Like [EpubReader.openBookStream], but a missing or broken table of contents only means that there are no chapters.
/// Webtoons from Toomics for example name their only page as table of contents, and there is none in it.
Future<EpubBookRef> openEpub(Stream<List<int>> bytes, int length) async {
  final archive = ZipDecoder().decodeStream(await InputFileStream.asRamFile(bytes.cast<Uint8List>(), length));
  final packagePath = (await RootFilePathReader.getRootFilePath(archive))!;
  final folder = ZipPathUtils.getDirectoryPath(packagePath);
  final package = await PackageReader.readPackage(archive, packagePath);

  _useNamesOfArchive(archive, folder, package);

  EpubNavigation navigation;
  try {
    navigation = folder.isEmpty
        ? await NavigationReader.readNavigation(_tocInFolder(archive, package, 'book'), 'book', package)
        : await NavigationReader.readNavigation(archive, folder, package);
  } catch (_) {
    navigation = EpubNavigation()..NavMap = (EpubNavigationMap()..Points = []);
  }

  final authors = [for (final creator in package.Metadata?.Creators ?? const []) creator.Creator as String?];
  final book = EpubBookRef(archive)
    ..Schema = (EpubSchema()
      ..ContentDirectoryPath = folder
      ..Package = package
      ..Navigation = navigation)
    ..Title = package.Metadata?.Titles?.firstOrNull ?? ''
    ..AuthorList = authors
    ..Author = authors.join(', ');
  return book..Content = _contentOf(book);
}

/// Decodes `%20` and the like, and leaves names alone that only look like it ("100%.jpg").
String decodeName(String name) {
  try {
    // only ASCII may stand next to a %20
    return Uri.decodeFull(name.replaceAllMapped(RegExp(r'[^\x00-\x7F]+'), (text) => Uri.encodeFull(text[0]!)));
  } on ArgumentError {
    return name;
  }
}

/// Package files write the names of the files encoded or not. Afterwards they are written as in the archive.
void _useNamesOfArchive(Archive archive, String folder, EpubPackage package) {
  final names = {for (final file in archive.files) file.name};
  for (final item in package.Manifest?.Items ?? const <EpubManifestItem>[]) {
    final href = item.Href;
    if (href == null) continue;
    final decoded = decodeName(href);
    item.Href = [href, decoded, decodeName(decoded)]
            .where((name) => names.contains(p.posix.normalize(p.posix.join(folder, name))))
            .firstOrNull ??
        decoded;
  }
  // the library looks for "my page.xhtml" as "my%20page.xhtml"
  for (final file in archive.files) {
    try {
      file.name = ZipPathUtils.combine(null, file.name) ?? file.name;
    } on FormatException {
      continue; // it cannot look for this one at all
    }
  }
}

/// The library decodes the names once more, so they are encoded for it.
EpubContentRef _contentOf(EpubBookRef book) {
  final items = book.Schema!.Package!.Manifest!.Items!;
  final names = [for (final item in items) item.Href];
  for (final item in items) {
    item.Href = item.Href == null ? null : Uri.encodeFull(item.Href!);
  }
  final content = ContentReader.parseContentMap(book);
  for (final (index, item) in items.indexed) {
    item.Href = names[index];
  }
  Map<String, T> byName<T extends EpubContentFileRef>(Map<String, T>? files) =>
      {for (final file in (files ?? <String, T>{}).values) file.FileName!: file};
  // the library does not know WebP, the format of many comics, and files it only under all files
  for (final file in content.AllFiles?.values ?? const <EpubContentFileRef>[]) {
    if (file is EpubByteContentFileRef && file.ContentMimeType?.toLowerCase() == 'image/webp') {
      content.Images![file.FileName!] = file;
    }
  }
  return content
    ..Html = byName(content.Html)
    ..Css = byName(content.Css)
    ..Images = byName(content.Images)
    ..Fonts = byName(content.Fonts)
    ..AllFiles = byName(content.AllFiles);
}

/// The library reads the table of contents of EPUB 3 only when the package file lies in a folder.
Archive _tocInFolder(Archive archive, EpubPackage package, String folder) {
  final tocs = {
    for (final item in package.Manifest?.Items ?? const <EpubManifestItem>[])
      if (item.Properties == 'nav' || item.Id == package.Spine?.TableOfContents) item.Href?.toLowerCase(),
  };
  final moved = Archive();
  for (final file in archive.files) {
    if (tocs.contains(file.name.toLowerCase())) {
      moved.addFile(ArchiveFile.bytes('$folder/${file.name}', file.content));
    }
  }
  return moved;
}
