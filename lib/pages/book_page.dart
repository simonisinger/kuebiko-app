import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../dialogs/edit_dialog.dart' show typeLabel;
import '../services/ebook/book_part.dart';
import '../widget/book_menu.dart';
import '../widget/cover.dart';
import '../widget/feedback.dart';
import '../widget/shelf.dart';

/// One book in front of its blurred cover: read, download, convert or edit it.
class BookPage extends StatefulWidget {
  const BookPage({super.key, required this.book});

  final Book book;

  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  Book get book => widget.book;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final state = AppScope.read(context);
    try {
      await state.loadDetails(book, again: book.hasDetails);
      if (state.series(book.seriesId) case final series?) await state.loadBooksOf(series);
    } catch (_) {
      // the page shows what is known
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final surface = Theme.of(context).colorScheme.surface;
    final gutter = Dimens.gutter(context);
    final series = state.series(book.seriesId);
    final l = context.l10n;

    final backdrop = SizedBox(
      height: 420,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 36, sigmaY: 36, tileMode: TileMode.clamp),
              child: CoverImage(book: book, withText: false),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [surface.withValues(alpha: .5), surface],
                stops: const [0, .95],
              ),
            ),
          ),
        ],
      ),
    );

    return ListView(
      key: PageStorageKey('book-${book.id}'),
      children: [
        Stack(
          children: [
            backdrop,
            Padding(
              padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.only(right: 10),
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                    ),
                    onPressed: () => context.canPop() ? context.pop() : context.go('/library/${book.libraryId}'),
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: Text(l.back),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, box) {
                      final wide = box.maxWidth >= 620;
                      final cover = SizedBox(
                        width: wide ? 230 : 150,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            boxShadow: [BoxShadow(color: Color(0x701F2041), blurRadius: 26, offset: Offset(0, 12))],
                          ),
                          child: _ReadingCover(book: book),
                        ),
                      );
                      final info = _Info(book: book, series: series);
                      return wide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                cover,
                                const SizedBox(width: 36),
                                Expanded(child: info),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [cover, const SizedBox(height: 20), info],
                            );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        if (book.source is PartedBook) _Parts(key: ValueKey(book.id), book: book),
        if (series != null)
          Shelf(
            title: l.moreFrom(series.name),
            books: (series.books ?? const <Book>[]).where((b) => b.id != book.id).toList(),
            link: '/series/${series.id}',
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.book, required this.series});

  final Book book;
  final Series? series;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final state = AppScope.of(context);
    final locale = Localizations.localeOf(context).toString();
    final facts = [
      if (book.type != null) (l.type, typeLabel(l, book.type!)),
      if (book.publisher.isNotEmpty) (l.publisher, book.publisher),
      if (book.released != null) (l.released, DateFormat.yMd(locale).format(book.released!)),
      if (book.language.isNotEmpty) (l.language, book.language),
      if (book.ageRating.isNotEmpty) (l.ageRating, book.ageRating),
      if (book.genres.isNotEmpty) (l.genres, book.genres.join(', ')),
      if (book.tags.isNotEmpty) (l.tags, book.tags.join(', ')),
      if (book.formats.isNotEmpty) (l.formats, book.formats.map((f) => f.label).join(', ')),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(book.name, style: text.headlineLarge),
        const SizedBox(height: 6),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(book.author, style: text.titleMedium),
            if (series != null)
              TextButton(onPressed: () => context.push('/series/${series!.id}'), child: Text(series!.name)),
          ],
        ),
        if (book.isReading || book.isFinished) ...[
          const SizedBox(height: 14),
          if (book.isFinished)
            Row(children: [const FinishedMark(), const SizedBox(width: 8), Text(l.finished)])
          else
            Row(
              children: [
                SizedBox(
                  width: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: ReadingBar(
                      value: book.progress,
                      height: 6,
                      track: Theme.of(context).brightness == Brightness.dark ? Brand.background : Brand.shadow2,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(child: Text(l.pageOf(book.page, book.maxPage), style: text.bodyMedium)),
              ],
            ),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () => BookActions.read(context, book),
              icon: const Icon(Icons.menu_book),
              label: Text(BookActions.readLabel(l, book)),
            ),
            if (BookActions.canDownload(state))
              _MenuButton(
                icon: Icons.download_outlined,
                label: l.download,
                items: BookActions.downloadItems(context, book),
              ),
            if (state.canConvert)
              _MenuButton(icon: Icons.swap_horiz, label: l.convert, items: BookActions.convertItems(context, book)),
            if (state.isAdmin)
              OutlinedButton.icon(
                onPressed: () => BookActions.edit(context, book),
                icon: const Icon(Icons.edit_outlined, size: 20),
                label: Text(l.edit),
              ),
            if (!book.isStored && !state.web) _StoreButton(book: book),
            if (BookActions.canRemoveFromDevice(state, book))
              OutlinedButton.icon(
                onPressed: () => BookActions.removeFromDevice(context, book),
                icon: const Icon(Icons.phonelink_erase, size: 20),
                label: Text(l.removeFromDevice),
              ),
            if (BookActions.canDelete(state))
              IconButton(
                tooltip: state.server == null ? l.delete : l.deleteOnServer,
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final router = GoRouter.of(context);
                  final library = book.libraryId;
                  if (await BookActions.delete(context, book)) {
                    router.canPop() ? router.pop() : router.go('/library/$library');
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SelectableText(book.description, style: text.bodyLarge?.copyWith(height: 1.55)),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 32,
          runSpacing: 14,
          children: [
            for (final (label, value) in facts)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: text.bodySmall),
                  Text(value, style: text.titleSmall),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

/// Keeps a book on this device to read it without a connection.
class _StoreButton extends StatefulWidget {
  const _StoreButton({required this.book});

  final Book book;

  @override
  State<_StoreButton> createState() => _StoreButtonState();
}

class _StoreButtonState extends State<_StoreButton> {
  bool _running = false;
  double? _progress;

  Future<void> _store() async {
    final state = AppScope.read(context);
    setState(() => _running = true);
    await attempt(context, () async {
      await for (final progress in state.store(widget.book)) {
        if (mounted) setState(() => _progress = progress);
      }
    });
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return OutlinedButton.icon(
      onPressed: _running ? null : _store,
      icon: _running
          ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(value: _progress, strokeWidth: 2))
          : const Icon(Icons.download_for_offline_outlined, size: 20),
      label: Text(
        !_running
            ? l.keepOffline
            : _progress == null
            ? l.preparing
            : '${l.downloading} ${(_progress! * 100).round()} %',
      ),
    );
  }
}

/// Parts of a book that are published and read on their own.
class _Parts extends StatelessWidget {
  const _Parts({super.key, required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    final locale = Localizations.localeOf(context).toString();
    return Loaded(
      load: () => state.partsOf(book),
      builder: (context, parts, _) => parts.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: EdgeInsets.symmetric(horizontal: gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.parts, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  for (final part in parts)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Text('${(part.source as BookPart).number}'),
                      title: Text(part.name),
                      subtitle: switch ((part.source as BookPart).releaseDate) {
                        final date? => Text(DateFormat.yMd(locale).format(date)),
                        null => null,
                      },
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/book/${part.id}'),
                    ),
                ],
              ),
            ),
    );
  }
}

/// A button that opens a list of formats.
class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.icon, required this.label, required this.items});

  final IconData icon;
  final String label;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: items,
      alignmentOffset: const Offset(0, 4),
      builder: (context, menu, _) => OutlinedButton(
        onPressed: items.isEmpty ? null : () => menu.isOpen ? menu.close() : menu.open(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 8),
            Text(label),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
    );
  }
}

/// The large cover reads the book like the button next to it (#47); covers in lists and shelves stay as they are.
class _ReadingCover extends StatefulWidget {
  const _ReadingCover({required this.book});

  final Book book;

  @override
  State<_ReadingCover> createState() => _ReadingCoverState();
}

class _ReadingCoverState extends State<_ReadingCover> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: BookActions.readLabel(context.l10n, widget.book),
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => BookActions.read(context, widget.book),
      onHover: (hover) => setState(() => _hover = hover),
      onFocusChange: (focus) => setState(() => _hover = focus),
      child: AnimatedScale(
        scale: _hover ? 1.03 : 1,
        duration: const Duration(milliseconds: 120),
        child: Cover(book: widget.book, radius: 8),
      ),
    ),
  );
}
