import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'book_card.dart';
import 'cover.dart';

/// A titled row of books that scrolls sideways. Without books it takes no space.
class Shelf extends StatefulWidget {
  const Shelf({super.key, required this.title, required this.books, this.link});

  final String title;
  final List<Book> books;

  /// Where the title leads to.
  final String? link;

  @override
  State<Shelf> createState() => _ShelfState();
}

class _ShelfState extends State<Shelf> {
  final _scroll = ScrollController();
  bool _hovered = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _page(int direction) {
    final position = _scroll.position;
    final target = position.pixels + direction * position.viewportDimension * .8;
    _scroll.animateTo(
      target.clamp(0, position.maxScrollExtent),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.books.isEmpty) return const SizedBox.shrink();
    final compact = Dimens.isCompact(context);
    final gutter = Dimens.gutter(context);
    final width = compact ? 124.0 : 160.0;
    final coverHeight = width / Cover.aspectRatio;
    final link = widget.link;

    Widget title = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(widget.title, style: Theme.of(context).textTheme.titleLarge)),
          if (link != null) Icon(Icons.chevron_right, color: KuebikoColors.of(context).muted),
        ],
      ),
    );
    if (link != null) {
      title = InkWell(borderRadius: BorderRadius.circular(6), onTap: () => context.go(link), child: title);
    }

    final row = ListView.separated(
      controller: _scroll,
      clipBehavior: Clip.none,
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(gutter, 6, gutter, 0),
      itemCount: widget.books.length,
      separatorBuilder: (_, _) => const SizedBox(width: 18),
      itemBuilder: (_, i) => SizedBox(
        width: width,
        child: BookCard(key: ValueKey(widget.books[i].id), book: widget.books[i]),
      ),
    );

    final arrows = ListenableBuilder(
      listenable: _scroll,
      builder: (context, _) {
        if (!_scroll.hasClients || !_scroll.position.hasContentDimensions) return const SizedBox.shrink();
        final position = _scroll.position;
        return Stack(
          children: [
            if (position.pixels > 4) _Arrow(left: true, height: coverHeight, onPressed: () => _page(-1)),
            if (position.pixels < position.maxScrollExtent - 4)
              _Arrow(left: false, height: coverHeight, onPressed: () => _page(1)),
          ],
        );
      },
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: gutter),
            child: title,
          ),
          MouseRegion(
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: SizedBox(
              height: coverHeight + BookCard.textHeight(context) + 12,
              child: Stack(
                children: [
                  row,
                  if (_hovered && !compact) Positioned.fill(child: arrows),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.left, required this.height, required this.onPressed});

  final bool left;
  final double height;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left ? 8 : null,
      right: left ? null : 8,
      top: 6 + height / 2 - 24,
      child: IconButton.filled(
        tooltip: left ? context.l10n.back : context.l10n.next,
        style: IconButton.styleFrom(
          backgroundColor: Brand.font,
          foregroundColor: Brand.background,
          fixedSize: const Size(48, 48),
          elevation: 6,
        ),
        icon: Icon(left ? Icons.chevron_left : Icons.chevron_right),
        onPressed: onPressed,
      ),
    );
  }
}
