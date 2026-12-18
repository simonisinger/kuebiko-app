import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'cover.dart';

/// The first volume in front of the next ones, so that a series does not look like a book.
class SeriesCard extends StatefulWidget {
  const SeriesCard({super.key, required this.series});

  final Series series;

  @override
  State<SeriesCard> createState() => _SeriesCardState();
}

class _SeriesCardState extends State<SeriesCard> {
  bool _active = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppScope.read(context).loadBooksOf(widget.series).catchError((_) => const <Book>[]);
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context); // the books arrive later
    final books = widget.series.books ?? const <Book>[];
    final text = Theme.of(context).textTheme;
    final done = books.where((b) => b.isFinished).length;

    final stack = AspectRatio(
      aspectRatio: Cover.aspectRatio,
      child: LayoutBuilder(
        builder: (context, box) {
          final step = box.maxWidth * .07;
          final behind = books.skip(1).take(2).toList();
          return Stack(
            children: [
              for (var i = behind.length; i > 0; i--)
                Positioned(
                  left: step * i,
                  right: step * (behind.length - i),
                  top: step * (behind.length - i) * 1.5,
                  bottom: step * i * 1.5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CoverImage(book: behind[i - 1], withText: false),
                        ColoredBox(color: Brand.font.withValues(alpha: .16 * i)),
                      ],
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: step * behind.length,
                top: step * behind.length * 1.5,
                bottom: 0,
                child: Container(
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _active ? KuebikoColors.of(context).accentText : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  decoration: const BoxDecoration(
                    boxShadow: [BoxShadow(color: Color(0x661F2041), blurRadius: 8, offset: Offset(2, 3))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (books.isEmpty) const ColoredBox(color: Brand.shadow) else CoverImage(book: books.first),
                        if (books.isNotEmpty && done == books.length)
                          const Positioned(right: 6, bottom: 6, child: FinishedMark())
                        else if (done > 0)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: ReadingBar(value: done / books.length),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onHover: (value) => setState(() => _active = value),
      onFocusChange: (value) => setState(() => _active = value),
      onTap: () => context.push('/series/${widget.series.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          stack,
          const SizedBox(height: 8),
          Text(
            widget.series.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleSmall?.copyWith(height: 1.15),
          ),
          Text(
            widget.series.books == null ? '' : context.l10n.volumeCount(books.length),
            style: text.bodySmall?.copyWith(height: 1.25),
          ),
        ],
      ),
    );
  }
}
