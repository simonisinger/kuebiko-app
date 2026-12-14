
import 'dart:convert';

import 'package:epubx_kuebiko/epubx_kuebiko.dart' as epubx;
import 'package:flutter/rendering.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show BookType;

import '../../cache/storage.dart';
import '../../enum/page_side.dart';
import '../../enum/read_direction.dart';
import '../../pages/reader/content/content_element.dart';
import '../../pages/reader/content/horizontal_line.dart';
import '../../pages/reader/content/image.dart';
import '../../pages/reader/content/multi_part_paragraph.dart';
import '../../pages/reader/content/part_paragraph.dart';
import '../../pages/reader/content/single_part_paragraph.dart';
import '../../services/css/property.dart';
import '../../services/css/rule.dart';
import '../../services/css_parser.dart';
import '../../services/ebook/models/epub_raw_content_element.dart';
import '../../services/ebook/reader_interface.dart';
import 'code_font.dart';
import 'open_epub.dart';
import 'page_sides.dart';
import 'package:path/path.dart' as p;

class EpubReader implements Reader {
  late final epubx.EpubBookRef _book;
  late final List<EpubRawContentElement> rawElements;
  late final Map<dom.Element, EpubRawContentElement> _rawOf;

  static Future<EpubReader> fromEpubBookRef(epubx.EpubBookRef book) async {
    EpubReader epubReader = EpubReader();
    epubReader._book = book;
    await epubReader.convert();
    return epubReader;
  }

  @override
  ReadDirection get readDirection => _book.Schema?.Package?.Spine?.ltr ?? true ? ReadDirection.ltr : ReadDirection.rtl;

  // the library leaves these rules out, so the package file is read once more
  @override
  late final Map<String, PageSide> pageSides = () {
    try {
      final folder = _book.Schema?.ContentDirectoryPath ?? '';
      final package = _book.EpubArchive()!.files.firstWhere(
        (file) => file.name.toLowerCase().endsWith('.opf') && p.posix.dirname(file.name) == (folder.isEmpty ? '.' : folder),
      );
      return readPageSides(utf8.decode(package.content));
    } catch (_) {
      return const <String, PageSide>{}; // the pages are arranged without rules
    }
  }();

  /// Books refer to pictures relative to the page, some relative to the package file.
  epubx.EpubByteContentFileRef? _imageOf(String page, String source) {
    final images = _book.Content!.Images!;
    final path = decodeName(source);
    return images[p.posix.normalize(p.posix.join(p.posix.dirname(page), path))] ??
        images[source.replaceAll('../', '')] ??
        images[path.replaceAll('../', '')];
  }

  /// `src` of a HTML picture, `href` or `xlink:href` of a picture inside SVG.
  static String? _sourceOf(dom.Element element) =>
      element.attributes['src'] ??
      element.attributes.entries
          .where((attribute) => attribute.key.toString().split(':').last == 'href')
          .map((attribute) => attribute.value)
          .firstOrNull;

  @override
  Future<void> convert() async {
    Map<String, CssParser> cssFiles = await _parseCssFiles();
    _EpubReaderTmpDataStorage elements = await _getHtmlElements(cssFiles);

    // looked up for every match of every rule, so a search through the whole book would be slow
    _rawOf = {
      for (final list in elements.elements.values)
        for (final element in list) element.contentElement: element,
    };

    // parse each css file
    cssFiles.forEach((cssFilename, cssFile) {
      for (CssRule cssRule in cssFile.rules) {
        if (elements.documents[cssFilename] == null) {
          continue;
        }
        // search through the css files and find matching html elements
        for (int d = 0; d < elements.documents[cssFilename]!.length; d++) {
          dom.Document document = elements.documents[cssFilename]![d];
          List<dom.Element> selectedElements;
          try {
            selectedElements = document.querySelectorAll(cssRule.selector);
          } catch (exception) {
            selectedElements = document.querySelectorAll('.${cssRule.selector}');
          }
          // match the elements to the css rules
          for (dom.Element selectedElement in selectedElements) {
            final EpubRawContentElement? rawContentElement = _rawOf[selectedElement];
            if (rawContentElement == null) continue;
            _addCssPropertyToRawContent(rawContentElement, cssRule.properties);
          }
        }
      }
      elements.documents[cssFilename];
    });
    List<EpubRawContentElement> allElements = [];
    elements.elements.forEach((key, value) => allElements.addAll(value));
    for (EpubRawContentElement element in allElements) {
      // Overwrite style attributes with inline style
      if (element.contentElement.attributes['style'] != null && element.contentElement.attributes['style']!.isNotEmpty) {
        List<String> inlineStylesRaw = element.contentElement.attributes['style']!.split(';');
        List<CssProperty> inlineStyles = inlineStylesRaw
            .map((String inlineStyle) => inlineStyle.trim().split(':'))
            // "color: red; " ends with an empty declaration
            .where((List<String> inlineStyle) => inlineStyle.length > 1)
            .map((List<String> inlineStyleList) => CssProperty(inlineStyleList[0], inlineStyleList[1]))
            .toList();
        for (CssProperty inlineStyle in inlineStyles) {
          try {
            CssProperty oldCssProperty = element.rules.firstWhere((CssProperty property) =>
            inlineStyle.propertyName == property.propertyName);
            element.rules.remove(oldCssProperty);
            element.rules.add(inlineStyle);
          } catch (e) {
            // do nothing
          }
        }
      }
    }
    rawElements = allElements;
  }

  @override
  Future<Map<String, Map<String, List<ContentElement>>>> convertToObjects() async {
    Map<String, Map<String, List<ContentElement>>> results = {};

    for (EpubRawContentElement rawContentElement in rawElements) {
      if(!results.containsKey(rawContentElement.chapter)){
        results[rawContentElement.chapter] = {};
      }
      if (!results[rawContentElement.chapter]!.containsKey(rawContentElement.fileName)) {
        results[rawContentElement.chapter]![rawContentElement.fileName] = [];
      }
      switch(rawContentElement.contentElement.localName) {
        case 'h1':
        case 'h2':
        case 'h3':
        case 'h4':
        case 'h5':
        case 'h6':
          TextStyle style = const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 30
          );
          results[rawContentElement.chapter]![rawContentElement.fileName]!.add(SinglePartParagraph(rawContentElement.contentElement.text, style));
        case 'hr':
          results[rawContentElement.chapter]![rawContentElement.fileName]!.add(HorizontalLine());
        case 'p':
          ContentElement contentElement;
          List<dom.Element> spanElements = rawContentElement.contentElement.querySelectorAll('span,em');

          if (spanElements.isNotEmpty) {
            List<PartParagraphElement> parts = [];
            String innerHtml = rawContentElement.contentElement.innerHtml;
            for (dom.Element spanElement in spanElements) {
              innerHtml = innerHtml.replaceAll(spanElement.outerHtml.trim(), ';%;{{${spanElements.indexOf(spanElement)}}};%;');
            }

            List<String> partsRaw = innerHtml.split(';%;');
            for (String part in partsRaw) {
              TextStyle style;
              String text;
              if (part.trim().isEmpty) {
                continue;
              }
              RegExp regex = RegExp(r'\{\{(\d+)}}');
              RegExpMatch? match = regex.firstMatch(part);
              if (match != null) {
                dom.Element spanElement = spanElements[int.tryParse(match.group(1)!)!];
                text = spanElement.text;

                List<CssProperty> rules = _rawOf[spanElement]!.rules;
                // detect and override the default css rules
                if (spanElement.attributes['style'] != null) {
                  List<CssProperty> localProperties = CssParser().parsePropertiesString(spanElement.attributes['style']!);
                  if (spanElement.localName == 'em') {
                    localProperties.add(CssProperty('font-weight', 'bold'));
                  }
                  for (CssProperty property in localProperties) {
                    rules.removeWhere((CssProperty tmpProperty) => property.propertyName == tmpProperty.propertyName);
                    rules.add(property);
                  }
                }
                style = convertCssPropertiesToTextStyle(rules);
              } else {
                text = part;
                style = const TextStyle();
              }

              parts.add(PartParagraphElement(style, text));
            }
            if (parts.isEmpty) {
              continue;
            }
            contentElement = MultiPartParagraphElement(parts);
          } else {
            List<String> lines = rawContentElement.contentElement.innerHtml.split(RegExp(r"<br *\/?>"));
            List<dom.Element> stylingElements = rawContentElement.contentElement.querySelectorAll('code,u,b');

            for (dom.Element stylingElement in stylingElements) {
              switch(stylingElement.localName) {
                case 'code':
                  rawContentElement.rules.add(CssProperty('font-family-force', codeFontFamily));
                  rawContentElement.rules.add(CssProperty('text-indent', '0'));
                case 'b':
                  rawContentElement.rules.add(CssProperty('font-weight', 'bold'));
                case 'u':
                  rawContentElement.rules.add(CssProperty('text-decoration', 'underline'));
              }
            }


            for (String line in lines) {
              contentElement = SinglePartParagraph(
                  line.replaceAll(RegExp(r'<[^>]*>'), '').trim(),
                  convertCssPropertiesToTextStyle(rawContentElement.rules)
              );
              results[rawContentElement.chapter]![rawContentElement.fileName]!.add(contentElement);
            }
          }

        case 'img':
        case 'image':
          final String? source = _sourceOf(rawContentElement.contentElement);
          if (source == null) {
            continue;
          }
          final image = _imageOf(rawContentElement.fileName, source);
          if (image == null) {
            continue; // the book is still readable without it
          }
          bool fullSize = false;
          if (source.contains('cover')) {
            fullSize = true;
          }

          results[rawContentElement.chapter]![rawContentElement.fileName]!.add(ImageContent(() async => image.getContentFileEntry().content, fullSize));
      }
    }
    // Thinking about refactor the result type and removing the filename because possible wrong order during rendering

    return results;
  }

  FontWeight? _handleFontWeight(String propertyValue) {
    FontWeight? fontWeight;
    switch (propertyValue.trim()) {
      case '100':
        fontWeight = FontWeight.w100;
      case '200':
        fontWeight = FontWeight.w200;
      case '300':
        fontWeight = FontWeight.w300;
      case '400':
        fontWeight = FontWeight.w400;
      case '500':
        fontWeight = FontWeight.w500;
      case '600':
        fontWeight = FontWeight.w600;
      case '700':
        fontWeight = FontWeight.w700;
      case '800':
        fontWeight = FontWeight.w800;
      case '900':
        fontWeight = FontWeight.w900;
      case 'bold':
        fontWeight = FontWeight.bold;
      case 'normal':
        fontWeight = FontWeight.normal;
    }
    return fontWeight;
  }

  FontStyle? _handleFontStyle(String propertyValue) {
    FontStyle? fontStyle;
    switch (propertyValue.trim()) {
      case 'italic':
        fontStyle = FontStyle.italic;
        break;
      case 'normal':
        fontStyle = FontStyle.normal;
        break;
    }

    return fontStyle;
  }

  TextStyle convertCssPropertiesToTextStyle(List<CssProperty> properties) {
    double? fontSize;
    double? fontSizeFactor;
    FontWeight? fontWeight;
    FontStyle? fontStyle;
    String? fontFamily;
    for (CssProperty property in properties) {
      switch (property.propertyName){
        case 'fontSize':
          //fontSize = double.tryParse(property.propertyValue.replaceAll('px', ''));
          fontSizeFactor = double.tryParse(property.propertyValue.replaceAll('em', ''));
          // 14 is the default font size of flutter
          fontSize = (fontSizeFactor ?? 1) * settings.fontSize;
        case 'font-weight':
          fontWeight = _handleFontWeight(property.propertyValue);
        case 'font-style':
          fontStyle = _handleFontStyle(property.propertyValue);
        case 'font-family-force':
          fontFamily = property.propertyValue.trim();
      }
    }

    return TextStyle(
        fontSize: fontSize,
        fontStyle: fontStyle,
        fontWeight: fontWeight,
        fontFamily: fontFamily ?? settings.fontFamily,
        fontFamilyFallback: fontFamily == codeFontFamily ? codeFontFamilyFallback : null
    );
  }

  void _addCssPropertyToRawContent(EpubRawContentElement contentElement, List<CssProperty> properties) {
    for (int i = 0; i < properties.length; i++) {
      CssProperty property = properties[i];
      try {
        CssProperty existingProperty = contentElement.rules.firstWhere((element) => element.propertyName == property.propertyName);
        contentElement.rules.remove(existingProperty);
      } catch(exception) {
        // Do nothing
      }
      contentElement.rules.add(property);
    }
  }

  Future<Map<String, CssParser>> _parseCssFiles() async {
    Map<String, CssParser> cssFiles = {};
    for (String key in _book.Content!.Css!.keys) {
      cssFiles[key] = CssParser.fromString(await _book.Content!.Css![key]!.readContentAsText());
    }
    return cssFiles;
  }

  void _removeAElements(dom.Document document) {
    List<dom.Element> elements = document.querySelectorAll('a');
    for(dom.Element element in elements) {
      if(element.parent!.localName! == 'p'){
        element.reparentChildren(element.parent!);
        element.remove();
      }
    }
  }

  static const _void = {
    'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link', 'meta', 'param', 'source', 'track', 'wbr', //
  };
  static final _selfClosed = RegExp(r"""<([A-Za-z][\w:.-]*)((?:\s+[^\s"'<>/=]+(?:\s*=\s*(?:"[^"]*"|'[^']*'))?)*)\s*/>""");

  /// Pages are XHTML, but the parser reads HTML: there `<script/>` stays open and swallows the rest of the page.
  static String closeElements(String page) => page.replaceAllMapped(
        _selfClosed,
        (match) => _void.contains(match[1]!.toLowerCase()) ? match[0]! : '<${match[1]}${match[2]}></${match[1]}>',
      );

  /// On Windows the library writes the paths of the chapters with `\`, which are in no manifest. It also decodes
  /// them once more.
  static void _fixPaths(List<epubx.EpubNavigationPoint> points) {
    for (final point in points) {
      final content = point.Content;
      final source = content?.Source;
      if (source != null) content!.Source = Uri.encodeFull(decodeName(source.replaceAll(r'\', '/')));
      _fixPaths(point.ChildNavigationPoints ?? const []);
    }
  }

  Future<_EpubReaderTmpDataStorage> _getHtmlElements(Map<String, CssParser> cssFiles) async {
    Map<String,List<EpubRawContentElement>> elements = {};
    Map<String, List<dom.Document>> documents = {};

    _fixPaths(_book.Schema?.Navigation?.NavMap?.Points ?? const []);
    List<epubx.EpubChapterRef> chapters;
    try {
      chapters = await _book.getChapters();
    } catch (_) {
      chapters = const []; // an entry leads to a page that is not in the book
    }
    // without a table of contents the whole book is one chapter with its name
    String chapter = chapters.firstOrNull?.Title ?? _book.Title ?? '';

    epubx.EpubChapterRef epubChapter;
    for (epubx.EpubSpineItemRef spine in _book.Schema!.Package!.Spine!.Items!) {
      String path = _book.Schema!.Package!.Manifest!.Items!.firstWhere((file) => file.Id == spine.IdRef).Href!;
      try {
        epubChapter = chapters.firstWhere((element) => element.ContentFileName == path);
        chapter = epubChapter.Title!;
      } catch(exception){
        // don`t do anything
      }


      final List<int> page;
      try {
        page = _book.Content!.Html![path]!.getContentFileEntry().content;
      } catch (_) {
        continue; // listed, but not in the file
      }
      dom.Document document = parse(closeElements(utf8.decode(page, allowMalformed: true)));
      _removeAElements(document);
      List<dom.Element> localElements = document.querySelectorAll('p,h1,h2,h3,h4,h5,h6,img,image,span,hr,em');
      String stylesheetName = '';
      if (document.querySelector('link[rel="stylesheet"]') != null) {
        stylesheetName = p.posix.normalize(
            document.querySelector('link[rel="stylesheet"]')!
                .attributes['href']!
                .replaceAll('../', '')
        );
      }

      if (!documents.containsKey(stylesheetName)) {
        documents.addAll({
          stylesheetName: []
        });
      }
      documents[stylesheetName]!.add(document);

      if (!elements.containsKey(stylesheetName)) {
        elements.addAll({
          stylesheetName: []
        });
      }
      for (dom.Element element in localElements) {
        elements[stylesheetName]!.add(EpubRawContentElement(cssFiles[stylesheetName] ?? CssParser(), element, chapter, path));
      }
    }

    return _EpubReaderTmpDataStorage(elements, documents);
  }

  @override
  BookType get bookType {
    bool isComic = _book.Schema?.Package?.Metadata?.MetaItems?.any((element) => element.Property == 'rendition:layout' && element.Content == 'pre-paginated') ?? false;
    return isComic ? BookType.comic : BookType.lightNovel;
  }
}

class _EpubReaderTmpDataStorage {
  final Map<String, List<EpubRawContentElement>> elements;
  final Map<String, List<dom.Document>> documents;

  _EpubReaderTmpDataStorage(this.elements, this.documents);
}