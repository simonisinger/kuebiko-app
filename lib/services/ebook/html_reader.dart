import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart';
import 'package:kuebiko_client/kuebiko_client.dart' hide BookType;

import '../../cache/storage.dart';
import '../../enum/page_side.dart';
import '../../enum/book_type.dart';
import '../../enum/read_direction.dart';
import '../../pages/reader/content/content_element.dart';
import '../../pages/reader/content/horizontal_line.dart';
import '../../pages/reader/content/image.dart';
import '../../pages/reader/content/multi_part_paragraph.dart';
import '../../pages/reader/content/part_paragraph.dart';
import '../../pages/reader/content/single_part_paragraph.dart';
import 'code_font.dart';
import 'reader_interface.dart';

/// Books which are delivered as html document instead of an epub.
/// Each chapter is a <section data-title="..."> element in the body of the document.
abstract interface class HtmlBook implements Book {}

class HtmlReader implements Reader {
  @override
  Map<String, PageSide> get pageSides => const {};

  static const String chapterTitleAttribute = 'data-title';
  static const TextStyle _headingStyle = TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: 30
  );

  final dom.Document _document;
  final Dio _imageClient = Dio();

  HtmlReader(String html) : _document = parse(html);

  /// creates the html document which can be read by this reader
  static String createDocument(List<({String title, String content})> chapters) {
    StringBuffer buffer = StringBuffer('<!DOCTYPE html><html><body>');
    for (({String title, String content}) chapter in chapters) {
      buffer.write('<section $chapterTitleAttribute="${_escapeAttribute(chapter.title)}">${chapter.content}</section>');
    }
    buffer.write('</body></html>');
    return buffer.toString();
  }

  static String _escapeAttribute(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll('<', '&lt;');

  @override
  Future<void> convert() async {
    // the html is parsed in the constructor
  }

  @override
  Future<Map<String, Map<String, List<ContentElement>>>> convertToObjects() async {
    Map<String, Map<String, List<ContentElement>>> results = {};
    List<dom.Element> sections = _document.querySelectorAll('section');
    for (int i = 0; i < sections.length; i++) {
      String title = sections[i].attributes[chapterTitleAttribute] ?? '';
      List<ContentElement> elements = [SinglePartParagraph(title, _headingStyle)];
      for (dom.Element element in sections[i].querySelectorAll('p,h1,h2,h3,h4,h5,h6,hr,img')) {
        elements.addAll(_convertElement(element));
      }
      // the chapter title is not unique on every website
      results[results.containsKey(title) ? '$title ($i)' : title] = {'chapter_$i': elements};
    }
    return results;
  }

  List<ContentElement> _convertElement(dom.Element element) {
    switch (element.localName) {
      case 'h1':
      case 'h2':
      case 'h3':
      case 'h4':
      case 'h5':
      case 'h6':
        String text = element.text.trim();
        return text.isEmpty ? [] : [SinglePartParagraph(text, _headingStyle)];
      case 'hr':
        return [HorizontalLine()];
      case 'img':
        Uri? source = Uri.tryParse(element.attributes['src'] ?? '');
        if (source == null || !source.hasScheme) {
          return [];
        }
        return [ImageContent(() => _loadImage(source), false)];
      case 'p':
        return _convertParagraph(element);
    }
    return [];
  }

  /// every line of the paragraph (separated by <br>) is a single element to improve the page calculation
  List<ContentElement> _convertParagraph(dom.Element paragraph) {
    TextStyle baseStyle = TextStyle(fontFamily: settings.fontFamily);
    List<List<PartParagraphElement>> lines = [[]];
    void collectParts(dom.Node node, TextStyle style) {
      switch (node) {
        case dom.Text text:
          lines.last.add(PartParagraphElement(style, text.text));
        case dom.Element element:
          switch (element.localName) {
            case 'br':
              lines.add([]);
              return;
            case 'em':
            case 'i':
              style = style.copyWith(fontStyle: FontStyle.italic);
            case 'strong':
            case 'b':
              style = style.copyWith(fontWeight: FontWeight.bold);
            case 'u':
              style = style.copyWith(decoration: TextDecoration.underline);
            case 'code':
              style = style.copyWith(fontFamily: codeFontFamily, fontFamilyFallback: codeFontFamilyFallback);
          }
          for (dom.Node child in element.nodes) {
            collectParts(child, style);
          }
      }
    }
    for (dom.Node node in paragraph.nodes) {
      collectParts(node, baseStyle);
    }

    List<ContentElement> elements = [];
    for (List<PartParagraphElement> parts in lines) {
      if (parts.map((part) => part.text).join().trim().isEmpty) {
        continue;
      }
      if (parts.every((part) => part.style == baseStyle)) {
        elements.add(SinglePartParagraph(parts.map((part) => part.text).join().trim(), baseStyle));
      } else {
        elements.add(MultiPartParagraphElement(parts));
      }
    }
    return elements;
  }

  Future<List<int>> _loadImage(Uri source) async {
    Response<List<int>> res = await _imageClient.getUri<List<int>>(
      source,
      options: Options(responseType: ResponseType.bytes)
    );
    return res.data!;
  }

  @override
  ReadDirection get readDirection => ReadDirection.ltr;

  @override
  BookType get bookType => BookType.novel;
}
