import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import 'package:kuebiko_client/kuebiko_client.dart' show BookType;

import '../cache/storage.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../enum/read_direction.dart';
import '../l10n.dart';
import '../services/ebook/pagination.dart';
import '../services/ebook/reader_interface.dart';
import '../services/reader/fullscreen.dart';
import '../services/reader/reader_cache.dart';
import '../services/storage/storage.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';
import '../widget/reader/page_turner.dart';
import '../widget/reader/scroll_reader.dart';
import 'reader/content/image.dart';
import 'reader/content/single_part_paragraph.dart';

enum Paper {
  cream(Brand.background, Brand.font),
  white(Color(0xFFFFFFFF), Color(0xFF1B1B22)),
  dark(Color(0xFF15162E), Color(0xFFD9D8C6));

  const Paper(this.ground, this.ink);
  final Color ground;
  final Color ink;
}

/// Loads a book onto this device if needed, lays it out for the size of the window and shows it as
/// a book whose pages turn.
class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key, required this.book});

  final Book book;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  static const _paperKey = 'design.reader.paper';
  static const _spacingKey = 'design.reader.spacing';
  static const _spreadWidth = 900.0;

  final _turner = GlobalKey<PageTurnerState>();
  final _scroller = GlobalKey<ScrollReaderState>();
  Reader? _reader;
  Pagination? _layout;
  Object? _error;
  double? _loading;
  Size? _size;
  Size? _laidOut;
  int _run = 0;
  Timer? _resize;

  /// Number of the page on the screen, starting at 1.
  int _page = 1;

  /// The first element on the page. It stays when the layout changes.
  int? _position;

  /// Width by height of the pages of a comic, as far as they were loaded.
  final Map<int, double> _aspects = {};

  bool _bars = true;
  Paper? _paper;
  double _spacing = 1.5;

  Book get _book => widget.book;
  /// Novels and comics remember on their own whether they are turned or scrolled.
  bool _scrolls = false;
  String get _modeKey => 'design.reader.scroll.${_comic ? 'comic' : 'novel'}';

  /// From right to left is only for pages that turn.
  bool get _rightToLeft => !_scrolls && _reader?.readDirection == ReadDirection.rtl;
  bool get _comic => _reader?.bookType == BookType.comic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    _resize?.cancel();
    if (!_bars && touchDevice) setFullscreen(false);
    super.dispose();
  }

  Duration _wheelEvent = Duration.zero, _wheelTurned = -const Duration(days: 1);
  double _wheel = 0;
  bool _swiped = false;

  /// Turning with the mouse wheel (#41): down is forward, also from right to left. A notch of a wheel turns one
  /// page; the many small steps of a touchpad add up and turn once per swipe. Ctrl + wheel is left to the zoom.
  void _wheelTurn(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || HardwareKeyboard.instance.isControlPressed) return;
    final dy = event.scrollDelta.dy;
    if (dy == 0) return;
    // the time of the event, not of the clock: events may arrive bunched
    final now = event.timeStamp;
    final pause = now - _wheelEvent > const Duration(milliseconds: 200);
    _wheelEvent = now;
    if (dy.abs() >= 50) {
      // a notch of a wheel: one page each, but never two at once
      if (now - _wheelTurned < const Duration(milliseconds: 120)) return;
    } else {
      if (pause) {
        _wheel = 0;
        _swiped = false;
      }
      if (_swiped) return;
      _wheel += dy;
      if (_wheel.abs() < 60) return;
      _swiped = true;
    }
    _wheelTurned = now;
    dy > 0 ? _next() : _previous();
  }

  /// A tap in the middle. Without the menu a handy or tablet also hides the bars of the system or browser.
  void _toggleBars() {
    setState(() => _bars = !_bars);
    if (touchDevice) setFullscreen(!_bars);
  }

  Future<void> _open() async {
    if (!mounted) return;
    final state = AppScope.read(context);
    setState(() => _error = null);
    try {
      final paper = await storage.read(key: _paperKey);
      _spacing = double.tryParse(await storage.read(key: _spacingKey) ?? '') ?? _spacing;
      if (!mounted) return;
      _paper =
          Paper.values.where((p) => p.name == paper).firstOrNull ??
          (Theme.of(context).brightness == Brightness.dark ? Paper.dark : Paper.cream);
      await state.loadDetails(_book).catchError((_) {});
      await for (final progress in state.store(_book)) {
        if (!mounted) return;
        setState(() => _loading = progress);
      }
      final reader = await StorageService.service.getEbookReader(_book.source);
      _reader = reader;
      final scrolls = await storage.read(key: _modeKey) == 'true';
      if (!mounted) return;
      setState(() => _scrolls = scrolls);
      await _layOut();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  /// Size of the text on one page. Both are part of the measuring and of [_pageWidget].
  static const _padding = EdgeInsets.symmetric(horizontal: 20, vertical: 20);

  TextStyle get _textStyle => (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
    fontSize: settings.fontSize,
    height: _spacing,
    letterSpacing: 0,
    color: _paper!.ink,
  );

  /// Splits the book into pages. Runs again when the window or the look of the text changes.
  Future<void> _layOut() async {
    final reader = _reader;
    final size = _size;
    if (reader == null || size == null) return;
    final run = ++_run;
    try {
      final layout = await Pagination.create(
        reader: reader,
        book: _book.source,
        size: _padding.deflateSize(size),
        style: _textStyle,
        textScaler: MediaQuery.textScalerOf(context),
        dividerHeight: Theme.of(context).dividerTheme.space ?? 16,
        cache: GetIt.instance.get<ReaderCacheService>(),
      );
      if (!mounted || run != _run) return;
      var position = _position;
      if (position == null) {
        position = await AppScope.read(context).progress.load(_book.source, layout.elementCount);
        // a finished book starts again
        if (position >= layout.elementCount) position = 0;
      }
      if (!mounted || run != _run) return;
      setState(() {
        _laidOut = size;
        _layout = layout;
        _position = position;
        _page = layout.pageAt(position!);
      });
      _measurePages();
    } catch (error) {
      if (mounted && run == _run) setState(() => _error = error);
    }
  }

  void _sized(Size size) {
    if (_size == size) return;
    final first = _size == null;
    _size = size;
    _resize?.cancel();
    // not for every step while a window is being dragged
    _resize = Timer(first ? Duration.zero : const Duration(milliseconds: 250), _restyle);
  }

  void _next() => _scrolls ? _scroller.currentState?.step(true) : _turner.currentState?.next();
  void _previous() => _scrolls ? _scroller.currentState?.step(false) : _turner.currentState?.previous();

  /// For the slider and the chapters.
  void _goTo(int page) {
    _turn(page);
    if (_scrolls) _scroller.currentState?.jump(_comic ? _page - 1 : _layout!.startOf(_page));
  }

  /// While a book is scrolled. Comics scroll by pictures, novels by paragraphs.
  void _scrolled(int item, {required bool atEnd, required bool settled}) {
    final layout = _layout!;
    final position = _comic ? layout.startOf(item + 1) : item;
    final page = atEnd ? layout.pages.length : layout.pageAt(position);
    _position = position;
    if (page != _page) setState(() => _page = page);
    if (settled) {
      AppScope.read(context).savePosition(_book, atEnd ? layout.elementCount : position, layout.elementCount);
    }
  }

  void _setMode(bool scrolls) {
    if (scrolls == _scrolls) return;
    storage.write(key: _modeKey, value: '$scrolls');
    setState(() => _scrolls = scrolls);
  }

  void _turn(int page) {
    final layout = _layout!;
    final target = page.clamp(1, layout.pages.length);
    final position = target == layout.pages.length ? layout.elementCount : layout.startOf(target);
    setState(() {
      _page = target;
      _position = layout.startOf(target);
    });
    AppScope.read(context).savePosition(_book, position, layout.elementCount);
    _measurePages();
  }

  /// The picture of a page of a comic; some files have empty paragraphs around it.
  ImageContent? _pictureOf(int page) {
    final content = _layout!.pages[page - 1].where((e) => !(e is SinglePartParagraph && e.text.trim().isEmpty));
    return content.length == 1 && content.first is ImageContent ? content.first as ImageContent : null;
  }

  /// Loads the pages around the current one before they are turned to.
  Future<void> _measurePages() async {
    final layout = _layout;
    if (!_comic || layout == null) return;
    final center = _page;
    for (final distance in const [0, 1, -1, 2, 3, -2, -3, 4, 5]) {
      final page = center + distance;
      if (page < 1 || page > layout.pages.length || _aspects.containsKey(page)) continue;
      final aspect = await _pictureOf(page)?.aspect.catchError((_) => null);
      if (!mounted || _layout != layout) return;
      if (aspect != null && aspect > 0) setState(() => _aspects[page] = aspect);
      if (_page != center) return; // turned meanwhile, which started this again
    }
  }

  /// Most pages of a comic have the same shape, so a known one stands for those still loading.
  double _aspectOf(int page) => _aspects[page] ?? _aspects.values.firstOrNull ?? .7;

  void _close() => context.canPop() ? context.pop() : context.go('/book/${_book.id}');

  Future<void> _showChapters() {
    final chapters = _layout!.chapters;
    final current = chapters.lastWhere((c) => c.page <= _page, orElse: () => chapters.first);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(maxWidth: 520, maxHeight: MediaQuery.sizeOf(context).height * .75),
      builder: (sheet) => ListView(
        shrinkWrap: true,
        children: [
          for (final (index, chapter) in chapters.indexed)
            ListTile(
              selected: chapter == current,
              title: Text(chapter.title.isEmpty ? context.l10n.chapter(index + 1) : chapter.title),
              trailing: Text('${chapter.page}'),
              onTap: () {
                Navigator.pop(sheet);
                _goTo(chapter.page);
              },
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Future<void> _showLook() async {
    final l = context.l10n;
    var fontSize = settings.fontSize;
    final spacing = _spacing;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (sheet) => StatefulBuilder(
        builder: (context, refresh) {
          final text = Theme.of(context).textTheme;
          final labels = {Paper.cream: l.paperCream, Paper.white: l.paperWhite, Paper.dark: l.paperDark};
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.readingMode, style: text.titleSmall),
                  const SizedBox(height: 10),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: false, icon: const Icon(Icons.auto_stories_outlined), label: Text(l.turnPages)),
                      ButtonSegment(value: true, icon: const Icon(Icons.swap_vert), label: Text(l.scrollText)),
                    ],
                    selected: {_scrolls},
                    onSelectionChanged: (choice) {
                      _setMode(choice.single);
                      refresh(() {});
                    },
                  ),
                  const SizedBox(height: 20),
                  Text(l.paper, style: text.titleSmall),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final paper in Paper.values)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
                                backgroundColor: paper.ground,
                                foregroundColor: paper.ink,
                                side: BorderSide(
                                  width: paper == _paper ? 3 : 1,
                                  color: paper == _paper
                                      ? KuebikoColors.of(context).accentText
                                      : Theme.of(context).colorScheme.outline,
                                ),
                              ),
                              onPressed: () {
                                setState(() => _paper = paper);
                                refresh(() {});
                                storage.write(key: _paperKey, value: paper.name);
                              },
                              child: Text(labels[paper]!),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (!_comic) ...[
                    const SizedBox(height: 20),
                    Text('${l.fontSize} ${fontSize.toStringAsFixed(1)}', style: text.titleSmall),
                    Slider(
                      value: fontSize.clamp(8, 40),
                      min: 8,
                      max: 40,
                      divisions: 64,
                      onChanged: (value) => refresh(() => fontSize = value),
                    ),
                    Text(l.lineSpacing, style: text.titleSmall),
                    Slider(
                      value: _spacing,
                      min: 1,
                      max: 2.2,
                      divisions: 12,
                      onChanged: (value) => refresh(() => _spacing = value),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 10)),
                        onPressed: () {
                          Navigator.pop(sheet);
                          this.context.push('/settings/reader').then((_) => _restyle());
                        },
                        icon: const Icon(Icons.font_download_outlined),
                        label: Text('${l.fontFamily}: ${settings.fontFamily}'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
    if (fontSize != settings.fontSize || spacing != _spacing) {
      settings.fontSize = fontSize;
      await storage.write(key: _spacingKey, value: _spacing.toStringAsFixed(2));
      await _restyle();
    }
  }

  Future<void> _restyle() async {
    if (!mounted) return;
    setState(() => _layout = null);
    await _layOut();
  }

  Widget _pageWidget(BuildContext context, int page) {
    final elements = _layout!.pages[page - 1];
    if (_comic) {
      if (_pictureOf(page) case final picture?) return SizedBox.expand(child: picture.renderPage());
      return DefaultTextStyle(
        style: _textStyle.copyWith(color: Paper.white.ink),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [for (final e in elements) Flexible(child: e.render())]),
        ),
      );
    }
    return DefaultTextStyle(
      style: _textStyle,
      child: ClipRect(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final element in elements) element.render()],
          ),
        ),
      ),
    );
  }

  /// Everything of the book below each other: the pictures of a comic, the paragraphs of a novel.
  Widget _column(Pagination layout) {
    final height = _size!.height;
    if (_comic) {
      return ScrollReader(
        key: _scroller,
        start: _page - 1,
        count: layout.pages.length,
        maxWidth: 900,
        line: .33,
        onItem: _scrolled,
        onTap: _toggleBars,
        builder: (context, index) {
          if (_pictureOf(index + 1) case final picture?) {
            return picture.renderInColumn(fill: true, aspect: _aspectOf(index + 1));
          }
          return DefaultTextStyle(
            style: _textStyle,
            child: Column(children: [for (final element in layout.pages[index]) element.render()]),
          );
        },
      );
    }
    final elements = [for (final page in layout.pages) ...page];
    final chapters = {for (final chapter in layout.chapters) layout.startOf(chapter.page)};
    return ScrollReader(
      key: _scroller,
      start: _position!,
      count: elements.length,
      maxWidth: 720,
      onItem: _scrolled,
      onTap: _toggleBars,
      builder: (context, index) => DefaultTextStyle(
        style: _textStyle,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            _padding.left,
            // a chapter starts after a gap
            index > 0 && chapters.contains(index) ? height * .18 : 0,
            _padding.right,
            index == elements.length - 1 ? 40 : 0,
          ),
          child: switch (elements[index]) {
            final ImageContent picture => Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: picture.renderInColumn(maxHeight: height * .9),
            ),
            final element => element.render(),
          },
        ),
      ),
    );
  }

  /// Two pages side by side only on a wide screen that lies across: a tablet upright gets one page.
  bool get _isSpread {
    final size = MediaQuery.sizeOf(context);
    return !_scrolls && size.width >= _spreadWidth && size.width > size.height;
  }

  Widget _content(BuildContext context) {
    final l = context.l10n;
    if (_error case final error?) return ErrorPanel(error: error, onRetry: _open);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _comic || _scrolls ? double.infinity : (_isSpread ? 1240 : 720)),
        child: LayoutBuilder(
          builder: (context, box) {
            final width = _isSpread
                ? box.maxWidth / 2
                : _scrolls && !_comic
                ? box.maxWidth.clamp(0.0, 720.0)
                : box.maxWidth;
            _sized(Size(width, box.maxHeight));
            final layout = _layout;
            // after a change of the size the old pages do not fit
            if (layout == null || _laidOut != _size) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(value: _reader == null ? _loading : null),
                    const SizedBox(height: 16),
                    Text(l.openingBook, style: TextStyle(color: _paper?.ink)),
                  ],
                ),
              );
            }
            if (_scrolls) return KeyedSubtree(key: ObjectKey(layout), child: _column(layout));
            return Listener(
              onPointerSignal: _wheelTurn,
              child: PageTurner(
              key: _turner,
              page: _page,
              pageCount: layout.pages.length,
              spread: _isSpread,
              rightToLeft: _rightToLeft,
              paper: _comic ? Colors.white : _paper!.ground,
              aspectOf: _comic ? _aspectOf : null,
              sideOf: (page) => layout.sides[page],
              onPage: _turn,
              onTapMiddle: _toggleBars,
              builder: _pageWidget,
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final paper = _paper ?? (Theme.of(context).brightness == Brightness.dark ? Paper.dark : Paper.cream);
    final ink = paper.ink;
    final layout = _layout;
    final count = layout?.pages.length ?? 0;

    Widget button(String label, IconData icon, VoidCallback? onPressed) => IconButton(
      tooltip: label,
      color: ink,
      disabledColor: ink.withValues(alpha: .3),
      icon: Icon(icon),
      onPressed: onPressed,
    );

    final top = Row(
      children: [
        button(l.closeBook, Icons.close, _close),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            _book.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ),
        button(l.chapters, Icons.list, layout == null || layout.chapters.isEmpty ? null : _showChapters),
        button(l.appearance, Icons.text_fields, layout == null ? null : _showLook),
      ],
    );
    final controls = Row(
      children: [
        button(l.previousPage, _scrolls ? Icons.expand_less : Icons.chevron_left, _scrolls || _page > 1 ? _previous : null),
        Expanded(
          child: Slider(
            value: _page.toDouble().clamp(1, count < 1 ? 1 : count.toDouble()),
            min: 1,
            max: count < 2 ? 2 : count.toDouble(),
            activeColor: paper == Paper.dark ? Brand.shadow2 : Brand.highlight,
            inactiveColor: ink.withValues(alpha: .2),
            semanticFormatterCallback: (value) => l.pageOf(value.round(), count),
            onChanged: count < 2 ? null : (value) => _goTo(value.round()),
          ),
        ),
        Text(count == 0 ? '' : '$_page / $count', textDirection: TextDirection.ltr, style: TextStyle(color: ink, fontSize: 13)),
        button(l.nextPage, _scrolls ? Icons.expand_more : Icons.chevron_right, _scrolls || _page < count ? _next : null),
      ],
    );
    // the bar runs like the book: arrows, slider and all
    final bottom = Directionality(
      textDirection: _rightToLeft ? TextDirection.rtl : TextDirection.ltr,
      child: controls,
    );
    Widget bar(Widget child) => AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: _bars ? 1 : 0,
      child: IgnorePointer(
        ignoring: !_bars,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), child: child),
      ),
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _rightToLeft ? _previous() : _next(),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _rightToLeft ? _next() : _previous(),
        const SingleActivator(LogicalKeyboardKey.pageDown): _next,
        const SingleActivator(LogicalKeyboardKey.pageUp): _previous,
        const SingleActivator(LogicalKeyboardKey.space): _next,
        if (_scrolls) ...{
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => _scroller.currentState?.move(120),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => _scroller.currentState?.move(-120),
        },
        const SingleActivator(LogicalKeyboardKey.escape): _close,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: paper.ground,
          body: SafeArea(
            child: Column(
              children: [
                bar(top),
                Expanded(child: _content(context)),
                bar(bottom),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
