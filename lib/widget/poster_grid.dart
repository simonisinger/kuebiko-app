import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../generated/i18n/app_localizations.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'book_card.dart';
import 'cover.dart';

/// Covers side by side, as many as fit.
class SliverPosterGrid extends StatelessWidget {
  const SliverPosterGrid({super.key, required this.itemCount, required this.itemBuilder});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    final compact = Dimens.isCompact(context);
    final gutter = Dimens.gutter(context);
    final gap = compact ? 12.0 : 20.0;
    final textHeight = BookCard.textHeight(context);
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 48),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.crossAxisExtent;
          final columns = ((available + gap) / ((compact ? 112 : 160) + gap)).floor().clamp(2, 14);
          final width = (available - gap * (columns - 1)) / columns;
          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: gap,
              mainAxisSpacing: 12,
              mainAxisExtent: width / Cover.aspectRatio + textHeight,
            ),
            delegate: SliverChildBuilderDelegate(itemBuilder, childCount: itemCount),
          );
        },
      ),
    );
  }
}

String sortLabel(AppLocalizations l, BookSort sort) => switch (sort) {
  BookSort.name => l.sortName,
  BookSort.upload => l.sortAdded,
  BookSort.published => l.sortReleased,
  BookSort.author => l.sortAuthor,
  BookSort.number => l.sortNumber,
};

/// All given books with a choice of the order. Used for "Alle" of a library and for a series.
class SortedBooks extends StatefulWidget {
  const SortedBooks({super.key, required this.books, required this.header, this.initialSort = BookSort.name});

  final List<Book> books;
  final Widget header;
  final BookSort initialSort;

  @override
  State<SortedBooks> createState() => _SortedBooksState();
}

class _SortedBooksState extends State<SortedBooks> {
  late BookSort _sort = widget.initialSort;
  bool _descending = false;

  void _sortBy(BookSort sort) => setState(() {
    _sort = sort;
    // newest first is what one looks for with dates
    _descending = sort == BookSort.upload || sort == BookSort.published;
  });

  @override
  Widget build(BuildContext context) {
    final books = AppState.sorted(widget.books, _sort, descending: _descending);
    final gutter = Dimens.gutter(context);
    final l = context.l10n;
    final bar = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        MenuAnchor(
          menuChildren: [
            for (final sort in BookSort.values)
              MenuItemButton(
                leadingIcon: Icon(sort == _sort ? Icons.check : null),
                onPressed: () => _sortBy(sort),
                child: Text(sortLabel(l, sort)),
              ),
          ],
          builder: (context, menu, _) => OutlinedButton.icon(
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            icon: const Icon(Icons.sort, size: 20),
            label: Text(l.sortedBy(sortLabel(l, _sort))),
          ),
        ),
        IconButton(
          tooltip: _descending ? l.descending : l.ascending,
          onPressed: () => setState(() => _descending = !_descending),
          icon: Icon(_descending ? Icons.arrow_downward : Icons.arrow_upward),
        ),
        const SizedBox(width: 4),
        Text(l.bookCount(books.length), style: Theme.of(context).textTheme.bodySmall),
      ],
    );

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: widget.header),
        SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 12), child: bar),
        ),
        SliverPosterGrid(
          itemCount: books.length,
          itemBuilder: (_, i) => BookCard(key: ValueKey(books[i].id), book: books[i]),
        ),
      ],
    );
  }
}
