import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/pages/reader/content/image.dart';
import 'package:kuebiko_web_client/services/ebook/epub_reader.dart';
import 'package:kuebiko_web_client/services/ebook/open_epub.dart';

/// A webtoon like those from Toomics: one page with all pictures, which is also named as table of contents.
List<int> webtoon({String version = '3.0', String properties = ' properties="nav"', String nav = ''}) {
  const xhtml = 'xmlns="http://www.w3.org/1999/xhtml"';
  final files = {
    'mimetype': 'application/epub+zip',
    'META-INF/container.xml':
        '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0"><rootfiles>'
        '<rootfile full-path="metadata.opf" media-type="application/oebps-package+xml"/></rootfiles></container>',
    'metadata.opf':
        '<package xmlns="http://www.idpf.org/2007/opf" version="$version" unique-identifier="uid">'
        '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>Chapter 0</dc:title>'
        '<dc:creator>Somebody</dc:creator><dc:language>de</dc:language><dc:identifier id="uid">1</dc:identifier>'
        '</metadata><manifest><item id="id0" href="0.xhtml" media-type="application/xhtml+xml"$properties/>'
        '<item id="a" href="images/a.png" media-type="image/png"/><item id="b" href="images/b.png" media-type="image/png"/>'
        '</manifest><spine><itemref idref="id0"/></spine></package>',
    '0.xhtml':
        '<html $xhtml><head><title>x</title></head><body>$nav<div><img src="images/a.png"/><img src="images/b.png"/></div>'
        '</body></html>',
    'images/a.png': 'a',
    'images/b.png': 'b',
  };
  final archive = Archive();
  files.forEach((name, text) => archive.addFile(ArchiveFile.bytes(name, utf8.encode(text))));
  return ZipEncoder().encode(archive);
}

/// The same webtoon with other names of the files, each once as in the package file and once as in the archive.
List<int> renamed(String inPackage, String inArchive) {
  final archive = Archive();
  for (final file in ZipDecoder().decodeBytes(webtoon()).files) {
    final text = utf8.decode(file.content).replaceAll('0.xhtml', '$inPackage.xhtml').replaceAll('a.png', '$inPackage.png');
    final name = file.name.replaceAll('0.xhtml', '$inArchive.xhtml').replaceAll('a.png', '$inArchive.png');
    archive.addFile(ArchiveFile.bytes(name, utf8.encode(text)));
  }
  return ZipEncoder().encode(archive);
}

void main() {
  final books = {
    'the page named as table of contents has none': webtoon(),
    'no table of contents is named': webtoon(properties: ''),
    'EPUB 2 without table of contents': webtoon(version: '2.0', properties: ''),
    'an entry leads to a missing page': webtoon(nav: '<nav><ol><li><a href="gone.xhtml">Gone</a></li></ol></nav>'),
  };

  books.forEach((name, bytes) {
    test('$name: the book opens as one chapter', () async {
      final book = await openEpub(Stream.value(bytes), bytes.length);
      expect(book.Title, 'Chapter 0');
      expect(book.Author, 'Somebody');
      final chapters = await (await EpubReader.fromEpubBookRef(book)).convertToObjects();
      expect(chapters.keys, ['Chapter 0']);
      expect(chapters['Chapter 0']!['0.xhtml'], [isA<ImageContent>(), isA<ImageContent>()]);
    });
  });

  final names = {
    'encoded in the package file': ('My%20page', 'My page'),
    'encoded in both': ('My%20page', 'My%20page'),
    'with a percent sign': ('100%', '100%'),
    'with other letters': ('第1話 é', '第1話 é'),
  };
  names.forEach((name, files) {
    test('names of files $name', () async {
      final bytes = renamed(files.$1, files.$2);
      final reader = await EpubReader.fromEpubBookRef(await openEpub(Stream.value(bytes), bytes.length));
      final pictures = (await reader.convertToObjects())['Chapter 0']!.values.single.cast<ImageContent>();
      expect(pictures, hasLength(2));
      expect(utf8.decode(await pictures.first.content), 'a');
    });
  });

  test('WebP pictures are pages too', () async {
    final archive = Archive();
    for (final file in ZipDecoder().decodeBytes(webtoon()).files) {
      final text = utf8.decode(file.content).replaceAll('a.png', 'a.webp').replaceAll(
          'href="images/a.webp" media-type="image/png"', 'href="images/a.webp" media-type="image/webp"');
      archive.addFile(ArchiveFile.bytes(file.name.replaceAll('a.png', 'a.webp'), utf8.encode(text)));
    }
    final bytes = ZipEncoder().encode(archive);
    final reader = await EpubReader.fromEpubBookRef(await openEpub(Stream.value(bytes), bytes.length));
    final pictures = (await reader.convertToObjects())['Chapter 0']!.values.single.cast<ImageContent>();
    expect(pictures, hasLength(2));
    expect(utf8.decode(await pictures.first.content), 'a');
  });

  test('a closed script does not swallow the page', () async {
    final bytes = webtoon(nav: '<script type="text/javascript" src="js/kobo.js"/><title/>');
    final reader = await EpubReader.fromEpubBookRef(await openEpub(Stream.value(bytes), bytes.length));
    expect((await reader.convertToObjects())['Chapter 0']!['0.xhtml'], hasLength(2));
    expect(EpubReader.closeElements('<br/><img src="a>b"/><p class="x" />'), '<br/><img src="a>b"/><p class="x"></p>');
  });

  test('a missing picture leaves the others', () async {
    final bytes = webtoon(nav: '<img src="gone.png"/>');
    final reader = await EpubReader.fromEpubBookRef(await openEpub(Stream.value(bytes), bytes.length));
    expect((await reader.convertToObjects())['Chapter 0']!['0.xhtml'], hasLength(2));
  });

  test('a table of contents is still used', () async {
    final bytes = webtoon(nav: '<nav><ol><li><a href="0.xhtml">Start</a></li></ol></nav>');
    final book = await openEpub(Stream.value(bytes), bytes.length);
    expect((await (await EpubReader.fromEpubBookRef(book)).convertToObjects()).keys, ['Start']);
  });
}
