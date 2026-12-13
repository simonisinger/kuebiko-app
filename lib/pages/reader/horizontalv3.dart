import 'package:event/event.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:kuebiko_client/kuebiko_client.dart' hide BookType;

import '../../cache/storage.dart';
import '../../enum/book_type.dart';
import '../../pages/reader/progress_mixin.dart';
import '../../services/ebook/ebook.dart';
import '../../services/ebook/reader_interface.dart';
import '../../services/reader/reader_cache.dart';
import '../../services/storage/storage.dart';
import '../../widget/cacheable_page_view.dart';
import '../../widget/reader/overlay_bottom.dart';
import '../../widget/reader/overlay_top.dart';
import '../../enum/read_direction.dart';
import 'content/content_element.dart';
import 'content/image.dart';

enum _ChangePageDirection {
  up,
  down
}

class HorizontalV3ReaderPage extends StatefulWidget {
  static final Event<Value<int>> pageUpdatedEvent = Event();
  static final Event<Value<bool>> showMenuChangedEvent = Event();
  final Book book;
  const HorizontalV3ReaderPage({super.key, required this.book});

  @override
  State<StatefulWidget> createState() => _HorizontalV3ReaderPageState();
}

class _HorizontalV3ReaderPageState extends State<HorizontalV3ReaderPage> with ProgressMixin {
  late final Reader reader;
  Map<String, Map<String, List<ContentElement>>> _contentElements = {};
  late final List<List<ContentElement>> _pages;
  bool _showMenu = false;
  late final PageController _pageController;
  double? _initialDragPosition;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initEbook());
  }

  Widget _showLoading() {
    return Stack(
        children: [
          Positioned.fill(
            child: Container(
              alignment: Alignment.topCenter,
              child: CircularProgressIndicator(),
            ),
          ),
          Positioned.fill(
              child: Container(
                  margin: const EdgeInsets.only(top: 200),
                  alignment: AlignmentDirectional.center,
                  child: const Text(
                    'Ebook wird geladen',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold
                    ),
                  )
              )
          )
        ]
    );
  }

  Widget _getPageWidget(BuildContext context, int index) => Container(
      padding: const EdgeInsets.only(top: 20),
      child: ListView(
        children: _pages[index].map((e) => e.render()).toList(),
      )
  );

  void _readerTap(TapUpDetails details) {
    final width = MediaQuery.of(context).size.width;
    final prevPage = width / 3;
    final nextPage = prevPage * 2;
    final position = details.globalPosition.dx;
    if (prevPage > position) {
      _changePage(_ChangePageDirection.down);
    } else if (nextPage < position) {
      _changePage(_ChangePageDirection.up);
    } else {
      _showMenu = !_showMenu;
      HorizontalV3ReaderPage.showMenuChangedEvent.broadcast(Value(_showMenu));
    }
  }

  void _readerHorizontalDragStart(DragStartDetails details) {
    _initialDragPosition = details.globalPosition.dx;
  }

  void _readerHorizontalDragUpdate(DragUpdateDetails details) {
    final width = MediaQuery.of(context).size.width;
    _pageController.page! * width + ((details.globalPosition.dx - _initialDragPosition!) * -1);
  }

  void _readerHorizontalDragCancel() {
    _initialDragPosition = null;
  }

  void _readerHorizontalDragEnd(DragEndDetails details) {
    _initialDragPosition = null;
  }

  void _updateChapter(int page) {
    HorizontalV3ReaderPage.pageUpdatedEvent.broadcast(Value(page));
    updateProgress(_pages[page].first, _pages, widget.book, reader.readDirection);
  }

  Widget _showReader() {
    return Stack(
        children: [
          KeyboardListener(
            focusNode: FocusNode(),
            onKeyEvent: (KeyEvent keyEvent) {

            },
            child: GestureDetector(
              onTapUp: _readerTap,
              onHorizontalDragStart: _readerHorizontalDragStart,
              onHorizontalDragUpdate: _readerHorizontalDragUpdate,
              onHorizontalDragCancel: _readerHorizontalDragCancel,
              onHorizontalDragEnd: _readerHorizontalDragEnd,
              child: CacheablePageView.builder(
                controller: _pageController,
                onPageChanged: _updateChapter,
                itemBuilder: _getPageWidget,
                itemCount: _pages.length,
                cachePageExtent: 1,
              ),
            ),
          ),
          ReaderOverlayTop(
            pages: _pages,
            contentElements: _contentElements,
          ),
          ReaderOverlayBottom(
            readDirection: reader.readDirection,
            pageController: _pageController,
            countPages: _pages.length
          ),
        ]
    );
  }

  void _changePage(_ChangePageDirection direction) {
    int newPage = _pageController.page!.ceil();
    switch (direction) {
      case _ChangePageDirection.up:
        newPage++;
        if (newPage == _pages.length) {
          return;
        }
      case _ChangePageDirection.down:
        if (newPage == 0) {
          return;
        }
        newPage--;
    }
    HorizontalV3ReaderPage.pageUpdatedEvent.broadcast(Value(newPage));
    _pageController.animateToPage(
        newPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.decelerate
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        child: _isLoaded ? _showReader() : _showLoading(),
      ),
    );
  }

  Future<void> _initEbook() async {
    Size size = MediaQuery
        .of(context)
        .size;
    double deviceHeight = size.height;
    // must match the style the Text widgets inherit while rendering
    // (the Scaffold's Material provides textTheme.bodyMedium as DefaultTextStyle)
    TextStyle baseStyle = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    TextScaler textScaler = MediaQuery.textScalerOf(context);
    double dividerHeight = Theme.of(context).dividerTheme.space ?? 16;
    reader = await StorageService.service.getEbookReader(widget.book);
    _contentElements = await reader.convertToObjects();

    double maxHeight = deviceHeight * 0.8;
    List<List<ContentElement>> pages = [];

    for (Map<String, List<ContentElement>> files in _contentElements.values) {
      for (List<ContentElement> elements in files.values) {
        for (ImageContent imageContent in elements.whereType<ImageContent>()) {
          imageContent.maxHeight = maxHeight - (imageContent.fullSize ? 0 : EbookService.imageVerticalPadding);
        }
      }
    }

    ReaderCacheService readerCache = GetIt.instance.get<ReaderCacheService>();

    Map<String, dynamic>? pageConfig = await readerCache.get(widget.book);

    if (
        pageConfig == null ||
        pageConfig['fontSize'] != settings.fontSize ||
        pageConfig['fontFamily'] != settings.fontFamily ||
        pageConfig['layoutVersion'] != ReaderCacheService.layoutVersion ||
        pageConfig['width'] != size.width ||
        pageConfig['height'] != size.height
    ) {
      for (String chapter in _contentElements.keys) {
        bool chapterChange = true;
        for (String filename in _contentElements[chapter]!.keys.toList()) {
          List<ContentElement> contentElements = _contentElements[chapter]![filename]!;

          if (reader.bookType == BookType.novel) {
            List<double> heights = await EbookService.generateHeight(
                contentElements,
                size.width,
                maxHeight,
                baseStyle: baseStyle,
                textScaler: textScaler,
                dividerHeight: dividerHeight
            );
            double tmpPageSize = 0;
            List<ContentElement> tmpPage = [];
            for (int i = 0; i < heights.length; i++) {
              tmpPageSize += heights[i];
              if (tmpPageSize > maxHeight || chapterChange) {
                // never emit empty pages (e.g. at the start of a chapter)
                if (tmpPage.isNotEmpty) {
                  pages.add(List.unmodifiable(tmpPage));
                }
                tmpPageSize = heights[i];
                tmpPage = [contentElements[i]];
                chapterChange = false;
              } else {
                tmpPage.add(contentElements[i]);
              }
            }
            if (tmpPage.isNotEmpty) {
              pages.add(List.unmodifiable(tmpPage));
            }
          } else if (contentElements.isNotEmpty) {
            pages.add(List.unmodifiable(contentElements));
          }
        }
      }
      await readerCache.write(widget.book, pages, size);
    } else {
      List<ContentElement> contentElementsList = [];
      for (String chapter in _contentElements.keys) {
        Map<String, List<ContentElement>> files = _contentElements[chapter]!;
        for (String fileName in files.keys) {
          contentElementsList.addAll(files[fileName]!);
        }
      }

      int startIndex = 0;
      for (int pageElementCount in pageConfig['pageMapping']) {
        int endIndex = startIndex + pageElementCount;
        pages.add(contentElementsList.sublist(startIndex, endIndex));
        startIndex = endIndex;
      }
    }

    if (reader.readDirection == ReadDirection.rtl) {
      _pages = List.unmodifiable(pages.reversed);
    } else {
      _pages = List.unmodifiable(pages);
    }

    Progress progress = await getProgress(widget.book, _pages);
    _pageController = PageController(
        initialPage: getPageFromIndex(
            progress.currentPage,
            _pages,
            reader.readDirection
        )
    );

    setState(() {
      _isLoaded = true;
    });
  }
}