import 'package:epubx_kuebiko/epubx_kuebiko.dart' as epubx;
import 'package:flutter/material.dart' show BoxConstraints, InlineSpan, Size, TextDirection, TextScaler, TextSpan, TextStyle;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:kuebiko_client/kuebiko_client.dart';
import 'package:path/path.dart' as p;

import '../../pages/reader/content/content_element.dart';
import '../../pages/reader/content/horizontal_line.dart';
import '../../pages/reader/content/image.dart';
import '../../pages/reader/content/multi_part_paragraph.dart';
import '../../pages/reader/content/single_part_paragraph.dart';
import '../ebook/epub_reader.dart';
import '../ebook/open_epub.dart';
import '../ebook/reader_interface.dart';

final class EbookService {

  static const progressUnsynchedKey = 'progress.unsynched';

  static final _volume = RegExp(
    r'^(?<series>.*?)[\s:,_\-–(]*(?:\b(?:vol(?:ume)?|band|bd|chapter|kapitel|ch)\.?|#)\s*(?<number>\d+(?:[.,]\d+)?)(?!\d)',
    caseSensitive: false,
  );
  static final _trailingNumber = RegExp(r'^(?<series>.+?)[\s_\-]+(?<number>\d{1,3}(?:[.,]\d+)?)$');

  /// Series and number in a title like "Frieren Vol. 12" or "Frieren 12".
  static ({String series, num number})? volumeOf(String title) {
    final match = _volume.firstMatch(title.trim()) ?? _trailingNumber.firstMatch(title.trim());
    if (match == null) return null;
    return (
      series: match.namedGroup('series')!.trim(),
      number: num.parse(match.namedGroup('number')!.replaceAll(',', '.')),
    );
  }

  /// [meta] is for libraries on this device. A server reads the file itself, so [hints] only has what it
  /// cannot find there: the pages as this app counts them and the volume, if it is only part of the title.
  static Future<({BookMeta meta, BookHints hints})?> parseEpubMeta(String filename, Stream<List<int>> data, int length) async {
    epubx.EpubBookRef ebook;
    try {
      ebook = await openEpub(data, length);
    } catch (e) {
      return null;
    }

    final metadata = ebook.Schema?.Package?.Metadata;
    final title = metadata?.Titles?.firstOrNull?.trim() ?? '';
    final volume = volumeOf(title);
    final hasSeries = metadata?.MetaItems?.any((item) =>
        (item.Name ?? item.Attributes?['name']) == 'calibre:series' ||
        item.Property == 'belongs-to-collection' ||
        item.Property == 'schema:isPartOf') ?? false;

    // count elements for max_page parameter
    Reader reader = await EpubReader.fromEpubBookRef(ebook);
    Map<String, Map<String, List<ContentElement>>> elements = await reader.convertToObjects();
    int maxPage = 0;
    elements.forEach((chapter, files) => files.forEach((file, contentElements) => maxPage += contentElements.length));

    return (
      meta: BookMeta(
        name: title.isEmpty ? p.basenameWithoutExtension(filename) : title,
        volNumber: volume?.number.toInt() ?? 1,
        releaseDate: DateTime.now(),
        author: ebook.Author ?? 'Unknown Author',
        language: metadata?.Languages?.firstOrNull ?? 'und',
        maxPage: maxPage,
      ),
      hints: BookHints(
        series: hasSeries ? null : volume?.series,
        number: hasSeries ? null : volume?.number,
        maxPage: maxPage > 0 ? maxPage : null,
      ),
    );
  }

  /// Horizontal padding (left + right) applied to text elements during rendering.
  static const double textHorizontalPadding = 20;

  /// Vertical padding (top + bottom) applied to text elements during rendering.
  static const double textVerticalPadding = 10;

  /// Vertical padding (top + bottom) applied to non full-size images during rendering.
  static const double imageVerticalPadding = 20;

  /// Measures the rendered height of every element.
  ///
  /// The returned list always has the same length as [elements].
  /// [baseStyle] and [textScaler] must match what the `Text` widgets use while
  /// rendering (DefaultTextStyle and MediaQuery text scaler), otherwise the
  /// measured heights differ from the real ones.
  static Future<List<double>> generateHeight(
      List<ContentElement> elements,
      double maxWidth,
      double maxHeight, {
        TextStyle? baseStyle,
        TextScaler textScaler = TextScaler.noScaling,
        double dividerHeight = 16,
      }) async {
    List<double> heights = [];
    BoxConstraints constraints = BoxConstraints(
      maxWidth: maxWidth - textHorizontalPadding,
      minHeight: 0.0,
      minWidth: 0.0,
    );

    double measureText(InlineSpan span) {
      RenderParagraph renderParagraph = RenderParagraph(
        span,
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      );
      renderParagraph.layout(constraints);
      return renderParagraph.size.height + textVerticalPadding;
    }

    TextStyle resolve(TextStyle style) => baseStyle?.merge(style) ?? style;

    for (ContentElement element in elements) {
      switch (element) {
        case ImageContent imageContent:
          // a file that is no picture takes the room of an error message
          final Size size = await imageContent.dimensions ?? Size(maxWidth, textHorizontalPadding);
          double padding = imageContent.fullSize ? 0 : imageVerticalPadding;
          double maxImageHeight = maxHeight - padding;
          double height = size.height;
          if (size.width > maxWidth) {
            height = maxWidth * size.height / size.width;
          }
          if (maxImageHeight < height) {
            height = maxImageHeight;
          }
          imageContent.maxHeight = maxImageHeight;
          heights.add(height + padding);
        case SinglePartParagraph singlePartParagraph:
          heights.add(measureText(TextSpan(
              text: singlePartParagraph.text,
              style: resolve(singlePartParagraph.style)
          )));
        case MultiPartParagraphElement multiPartParagraphElement:
          heights.add(measureText(TextSpan(
              style: baseStyle,
              children: multiPartParagraphElement.textElements.map(
                      (e) => TextSpan(text: e.text, style: e.style)
              ).toList()
          )));
        case HorizontalLine _:
          heights.add(dividerHeight);
        default:
          heights.add(0);
      }
    }

    return heights;
  }
}