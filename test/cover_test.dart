import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/services/ebook/cover.dart';
import 'package:kuebiko_web_client/services/ebook/open_epub.dart';

/// The cover of a book with these pictures in the package file and this first page.
Future<String?> cover(String body, {String meta = '', String second = '', String name = '2', String version = '3.0'}) async {
  final files = {
    'mimetype': 'application/epub+zip',
    'META-INF/container.xml':
        '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0"><rootfiles>'
        '<rootfile full-path="OEBPS/book.opf" media-type="application/oebps-package+xml"/></rootfiles></container>',
    'OEBPS/book.opf':
        '<package xmlns="http://www.idpf.org/2007/opf" version="$version" unique-identifier="uid">'
        '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>Book</dc:title>'
        '<dc:language>de</dc:language><dc:identifier id="uid">1</dc:identifier>$meta</metadata><manifest>'
        '<item id="p" href="text/p.xhtml" media-type="application/xhtml+xml"/>'
        '<item id="a" href="images/1.jpg" media-type="image/jpeg"/>'
        '<item id="b" href="images/$name.jpg" media-type="image/jpeg"$second/>'
        '</manifest><spine><itemref idref="p"/></spine></package>',
    'OEBPS/text/p.xhtml': '<html xmlns="http://www.w3.org/1999/xhtml"><head><title>x</title></head><body>$body</body></html>',
    'OEBPS/images/1.jpg': 'first',
    'OEBPS/images/$name.jpg': 'second',
  };
  final archive = Archive();
  files.forEach((name, text) => archive.addFile(ArchiveFile.bytes(name, utf8.encode(text))));
  final bytes = ZipEncoder().encode(archive);
  final found = await coverOf(await openEpub(Stream.value(bytes), bytes.length));
  return found == null ? null : utf8.decode(found);
}

void main() {
  const img = '<p><img src="../images/1.jpg"/></p>';
  const svg = '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">'
      '<image xlink:href="../images/1.jpg"/></svg>';

  test('the picture of the first page is the cover if none is marked', () async {
    expect(await cover(img), 'first');
    expect(await cover(svg), 'first');
  });

  test('a marked cover comes first', () async {
    expect(await cover(img, second: ' properties="cover-image"'), 'second');
    expect(await cover(img, meta: '<meta name="cover" content="b"/>'), 'second');
    expect(await cover(img, meta: '<meta name="cover" content="b"/>', version: '2.0'), 'second');
    expect(await cover(img, name: 'Cover'), 'second');
  });

  test('a mark that leads nowhere does not matter', () async {
    expect(await cover(img, meta: '<meta name="cover" content="gone"/>', version: '2.0'), 'first');
  });

  test('text, several pictures or a missing one are no cover', () async {
    expect(await cover('$img<p>${'text ' * 20}</p>'), isNull);
    expect(await cover('$img<img src="../images/2.jpg"/>'), isNull);
    expect(await cover('<img src="../images/3.jpg"/>'), isNull);
  });
}
