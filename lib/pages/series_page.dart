import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';
import '../widget/poster_grid.dart';
import 'message_page.dart';

/// Only the books of one series, otherwise like "Alle" of a library.
class SeriesPage extends StatelessWidget {
  const SeriesPage({super.key, required this.series});

  final Series series;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final library = state.library(series.libraryId);
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    return Loaded(
      key: ValueKey(series.id),
      load: () => state.loadBooksOf(series),
      builder: (context, loaded, _) => SortedBooks(
      books: series.books ?? loaded,
      initialSort: BookSort.number,
      header: Padding(
        padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (library != null)
              TextButton.icon(
                style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 10)),
                onPressed: () => context.go('/library/${library.id}/series'),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: Text(l.seriesIn(library.name)),
              ),
            PageTitle(series.name),
            const SizedBox(height: 4),
            if (series.author.isNotEmpty) Text(series.author, style: Theme.of(context).textTheme.bodyMedium),
            if (series.source.description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Text(series.source.description, style: Theme.of(context).textTheme.bodyMedium),
                ),
              ),
            if (state.isAdmin && (series.books ?? loaded).isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton.icon(
                  onPressed: () => _delete(context),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(l.deleteSeries),
                ),
              ),
          ],
        ),
      ),
    ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final state = AppScope.read(context);
    final router = GoRouter.of(context);
    final l = context.l10n;
    final sure = await confirm(
      context,
      title: l.deleteTitle(series.name),
      text: l.deleteSeriesText,
      action: l.delete,
    );
    if (!sure || !context.mounted) return;
    var gone = false;
    final worked = await attempt(context, () async => gone = await state.deleteSeries(series));
    // with books that arrived meanwhile the page stays and shows them
    if (worked && gone) router.go('/library/${series.libraryId}/series');
  }
}
