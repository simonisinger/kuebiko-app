import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuebiko_web_client/services/ebook/ebook.dart';

List<int> epub(String title, {String meta = ''}) {
  final files = {
    'mimetype': 'application/epub+zip',
    'META-INF/container.xml':
        '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0"><rootfiles>'
        '<rootfile full-path="book.opf" media-type="application/oebps-package+xml"/></rootfiles></container>',
    'book.opf':
        '<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="uid">'
        '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>$title</dc:title>'
        '<dc:creator>Somebody</dc:creator><dc:language>de</dc:language><dc:identifier id="uid">1</dc:identifier>$meta'
        '</metadata><manifest><item id="p" href="p.xhtml" media-type="application/xhtml+xml"/>'
        '<item id="a" href="a.png" media-type="image/png"/></manifest>'
        '<spine><itemref idref="p"/></spine></package>',
    'p.xhtml': '<html xmlns="http://www.w3.org/1999/xhtml"><head><title>x</title></head><body><img src="a.png"/></body></html>',
    'a.png': 'a',
  };
  final archive = Archive();
  files.forEach((name, text) => archive.addFile(ArchiveFile.bytes(name, utf8.encode(text))));
  return ZipEncoder().encode(archive);
}

void main() {
  final titles = <String, (String, num)?>{
    'Ab sofort Schwester! VOL. 19': ('Ab sofort Schwester!', 19),
    'Ab sofort Schwester! VOL. 20': ('Ab sofort Schwester!', 20),
    'Ab sofort Schwester! VOL. 1 (Deutsch)': ('Ab sofort Schwester!', 1),
    'Fairy Tail volume 45': ('Fairy Tail', 45),
    'Frieren, Band 07': ('Frieren', 7),
    'Frieren Bd.112': ('Frieren', 112),
    'The Great Cleric: Volume 8 – Part 2': ('The Great Cleric', 8),
    'Frieren (Vol. 12.5)': ('Frieren', 12.5),
    'Frieren #3': ('Frieren', 3),
    'Frieren 12': ('Frieren', 12),
    '2.5 Dimensional Seduction Vol. 13': ('2.5 Dimensional Seduction', 13),
    'Blade Runner 2049': null,
    '1984': null,
    'Frankenstein': null,
    'Husband 3 Nights': null,
  };
  titles.forEach((title, expected) {
    test('volume of "$title"', () {
      final volume = EbookService.volumeOf(title);
      expect(volume == null ? null : (volume.series, volume.number), expected);
    });
  });

  Future<Map<String, dynamic>> hints(List<int> bytes) async =>
      (await EbookService.parseEpubMeta('file.epub', Stream.value(bytes), bytes.length))!.hints.toMap();

  test('the server gets series and number from the title, but no title of its own', () async {
    expect(await hints(epub('Frieren VOL. 19')), {'series': 'Frieren', 'number': 19, 'max_page': 1});
  });

  test('a book without a number is not volume 1', () async {
    expect(await hints(epub('Frankenstein')), {'max_page': 1});
  });

  test('the series in the file comes before the title', () async {
    const series = '<meta name="calibre:series" content="Frieren"/><meta name="calibre:series_index" content="4"/>';
    expect(await hints(epub('Something 19', meta: series)), {'max_page': 1});
  });

  test('on this device a book keeps its whole title', () async {
    final bytes = epub('Frieren VOL. 19');
    final meta = (await EbookService.parseEpubMeta('file.epub', Stream.value(bytes), bytes.length))!.meta;
    expect((meta.name, meta.volNumber), ('Frieren VOL. 19', 19));
  });
}
