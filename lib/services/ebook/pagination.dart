import 'package:flutter/painting.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show Book, BookType;

import '../../enum/page_side.dart';
import '../../pages/reader/content/content_element.dart';
import '../../pages/reader/content/image.dart';
import '../reader/reader_cache.dart';
import 'ebook.dart';
import 'reader_interface.dart';

/// A book split into pages for one size of page and one style of text. The pages are in reading
/// order, also for books that are read from right to left.
class Pagination {
  Pagination(this.pages, this.chapters, [this.sides = const {}]) {
    var count = 0;
    for (final page in pages) {
      _starts.add(count);
      count += page.length;
    }
    elementCount = count;
  }

  final List<List<ContentElement>> pages;
  final List<({String title, int page})> chapters;

  /// Where pages of a comic lie in an open book, if the book tells it.
  final Map<int, PageSide> sides;
  final List<int> _starts = [];
  late final int elementCount;

  /// Pages are counted from 1, elements from 0.
  int startOf(int page) => _starts[page - 1];

  int pageAt(int position) {
    var page = 1;
    while (page < pages.length && _starts[page] <= position) {
      page++;
    }
    return page;
  }

  static Future<Pagination> create({
    required Reader reader,
    required Book book,
    required Size size,
    required TextStyle style,
    required TextScaler textScaler,
    required double dividerHeight,
    required ReaderCacheService cache,
  }) async {
    final content = await reader.convertToObjects();
    for (final files in content.values) {
      for (final elements in files.values) {
        for (final image in elements.whereType<ImageContent>()) {
          image.maxHeight = size.height - (image.fullSize ? 0 : EbookService.imageVerticalPadding);
        }
      }
    }
    final known = await cache.get(book, size, style, textScaler);
    final pages = <List<ContentElement>>[];
    final chapters = <({String title, int page})>[];

    for (final MapEntry(key: title, value: files) in content.entries) {
      chapters.add((title: title, page: pages.length + 1));
      for (final elements in files.values) {
        if (elements.isEmpty || known != null) continue;
        if (reader.bookType != BookType.lightNovel) {
          pages.add(elements);
          continue;
        }
        final heights = await EbookService.generateHeight(
          elements,
          size.width,
          size.height,
          baseStyle: style,
          textScaler: textScaler,
          dividerHeight: dividerHeight,
        );
        var page = <ContentElement>[];
        var used = 0.0;
        for (final (index, element) in elements.indexed) {
          if (page.isNotEmpty && used + heights[index] > size.height) {
            pages.add(page);
            page = [];
            used = 0;
          }
          page.add(element);
          used += heights[index];
        }
        pages.add(page);
      }
    }

    if (known != null) {
      final elements = [
        for (final files in content.values)
          for (final list in files.values) ...list,
      ];
      var start = 0;
      for (final count in known.counts) {
        pages.add(elements.sublist(start, start += count));
      }
      for (final (index, page) in known.chapters.indexed) {
        chapters[index] = (title: chapters[index].title, page: page);
      }
    } else if (pages.isNotEmpty) {
      await cache.write(
        book,
        size,
        style,
        textScaler,
        counts: [for (final page in pages) page.length],
        chapters: [for (final chapter in chapters) chapter.page],
      );
    }
    if (pages.isEmpty) throw StateError('the book has no pages');
    final sides = <int, PageSide>{};
    if (reader.bookType != BookType.lightNovel) {
      final files = [
        for (final chapter in content.values)
          for (final MapEntry(:key, :value) in chapter.entries)
            if (value.isNotEmpty) key,
      ];
      for (final (index, file) in files.indexed) {
        if (reader.pageSides[file] case final side?) sides[index + 1] = side;
      }
    }
    return Pagination(
      pages,
      // empty files at the end have no page of their own
      [for (final chapter in chapters) (title: chapter.title, page: chapter.page.clamp(1, pages.length))],
      sides,
    );
  }
}
