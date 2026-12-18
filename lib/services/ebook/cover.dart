import 'dart:typed_data';

import 'package:epubx_kuebiko/epubx_kuebiko.dart' hide EpubReader;
import 'package:html/parser.dart' show parse;
import 'package:path/path.dart' as p;

import 'epub_reader.dart' show EpubReader;
import 'open_epub.dart';

/// The cover of a book, found like on the server: a marked one, else a picture named so, else the first page if it is
/// a single picture. The library only knows the mark of EPUB 2 and fails if it leads nowhere.
Future<Uint8List?> coverOf(EpubBookRef book) async {
  final package = book.Schema?.Package;
  final images = book.Content?.Images ?? const <String, EpubByteContentFileRef>{};
  final items = package?.Manifest?.Items ?? const <EpubManifestItem>[];
  final marked = {
    for (final item in package?.Metadata?.MetaItems ?? const [])
      if ((item.Name ?? item.Attributes?['name']) == 'cover') item.Attributes?['content'] ?? item.Content,
  };
  final path = items.where((item) => item.Properties?.split(' ').contains('cover-image') ?? false).firstOrNull?.Href ??
      items.where((item) => marked.contains(item.Id)).firstOrNull?.Href ??
      images.keys.where((name) => name.toLowerCase().contains('cover')).firstOrNull ??
      await _firstPage(book, items);
  final bytes = await images[path]?.readContentAsBytes();
  return bytes == null ? null : Uint8List.fromList(bytes);
}

Future<String?> _firstPage(EpubBookRef book, List<EpubManifestItem> items) async {
  final first = book.Schema?.Package?.Spine?.Items?.firstOrNull?.IdRef;
  final page = items.where((item) => item.Id == first).firstOrNull?.Href;
  final text = await book.Content?.Html?[page]?.readContentAsText();
  if (page == null || text == null) return null;
  final body = parse(EpubReader.closeElements(text)).body;
  final pictures = body?.querySelectorAll('img, image') ?? const [];
  // text, or a webtoon with the strips of one long page
  if (pictures.length != 1 || body!.text.trim().length >= 40) return null;
  final source = EpubReader.sourceOf(pictures.single);
  return source == null ? null : p.posix.normalize(p.posix.join(p.posix.dirname(page), decodeName(source)));
}
