import 'package:xml/xml.dart';

import '../../enum/page_side.dart';
import 'open_epub.dart' show decodeName;

/// The arrangement of the pages of a book with a fixed layout, as its package file tells it
/// (`page-spread-left`, `-right` and `-center`, also with the prefix `rendition:`). The keys are the
/// paths of the pages as they are in the manifest. Pages without a rule are missing.
Map<String, PageSide> readPageSides(String package) {
  final document = XmlDocument.parse(package);
  Iterable<XmlElement> all(String name) =>
      document.descendants.whereType<XmlElement>().where((element) => element.name.local == name);

  final paths = {for (final item in all('item')) item.getAttribute('id'): decodeName(item.getAttribute('href') ?? '')};
  final single = all('meta').any(
    (meta) => meta.getAttribute('property') == 'rendition:spread' && meta.innerText.trim() == 'none',
  );
  final sides = <String, PageSide>{};
  for (final page in all('itemref')) {
    final path = paths[page.getAttribute('idref')];
    if (path == null) continue;
    final rules = (page.getAttribute('properties') ?? '')
        .split(RegExp(r'\s+'))
        .map((rule) => rule.replaceFirst('rendition:', ''))
        .toSet();
    final side = single || rules.contains('spread-none')
        ? PageSide.center
        : PageSide.values.where((side) => rules.contains('page-spread-${side.name}')).firstOrNull;
    if (side != null) sides[path] = side;
  }
  return sides;
}
