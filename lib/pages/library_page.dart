import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';
import '../widget/library_menu.dart';
import '../widget/pin_button.dart';
import '../widget/poster_grid.dart';
import '../widget/series_card.dart';
import '../widget/shelf.dart';
import 'message_page.dart';

enum LibraryTab {
  dashboard(''),
  all('/all'),
  series('/series');

  const LibraryTab(this.path);
  final String path;
}

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key, required this.library, required this.tab});

  final Library library;
  final LibraryTab tab;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final header = _Header(library: library, tab: tab);

    switch (tab) {
      case LibraryTab.dashboard:
        final all = '/library/${library.id}/all';
        return ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            header,
            const SizedBox(height: 12),
            Shelf(title: l.continueReading, books: state.continueReading(library.id)),
            Shelf(title: l.upNext, books: state.nextVolumes(library.id)),
            Shelf(title: l.recentlyAdded, books: state.recentlyAdded(library.id), link: all),
            Shelf(title: l.recentlyReleased, books: state.recentlyReleased(library.id), link: all),
            Shelf(title: l.suggestions, books: state.suggestions(library.id)),
            Shelf(title: l.finished, books: state.finished(library.id)),
            if (state.inLibrary(library.id).isEmpty && !state.isLoading)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: MessagePage(title: l.emptyTitle, text: state.canUpload ? l.emptyLibraryText : l.emptyText),
              ),
          ],
        );
      case LibraryTab.all:
        return SortedBooks(key: ValueKey(library.id), header: header, books: state.inLibrary(library.id));
      case LibraryTab.series:
        final series = state.seriesOf(library.id);
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: header),
            if (series.isEmpty && state.error != null)
              SliverToBoxAdapter(child: ErrorPanel(error: state.error!, onRetry: state.load))
            else if (series.isEmpty && state.isLoading)
              const SliverToBoxAdapter(
                child: Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator())),
              )
            else if (series.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: MessagePage(
                  title: l.noSeriesTitle,
                  text: l.noSeriesText,
                ),
              )
            else ...[
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
              SliverPosterGrid(
                itemCount: series.length,
                itemBuilder: (_, i) => SeriesCard(series: series[i]),
              ),
            ],
          ],
        );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.library, required this.tab});

  final Library library;
  final LibraryTab tab;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = AppScope.of(context);
    // providers without libraries only have series, local libraries have none
    final tabs = [
      if (library.source != null) ...[LibraryTab.dashboard, LibraryTab.all],
      if (state.hasSeries) LibraryTab.series,
    ];
    String label(LibraryTab t) => switch (t) {
      LibraryTab.dashboard => l.dashboard,
      LibraryTab.all => l.all,
      LibraryTab.series => l.series,
    };
    final colors = KuebikoColors.of(context);
    final gutter = Dimens.gutter(context);
    Widget tabButton(LibraryTab t) {
      final selected = t == tab;
      return Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: () => context.go('/library/${library.id}${t.path}'),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            margin: const EdgeInsets.only(right: 28),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: selected ? colors.accentText : Colors.transparent, width: 3)),
            ),
            child: Text(
              label(t),
              style: TextStyle(
                fontSize: 16,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Theme.of(context).colorScheme.onSurface : colors.muted,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: PageTitle(library.name, trailing: library.source == null ? null : PinButton(library: library)),
              ),
              if (Dimens.isCompact(context))
                LibraryMenuButton(library: library)
              else if (state.isAdmin) ...[
                TextButton.icon(
                  onPressed: () => LibraryActions.scan(context, library),
                  icon: const Icon(Icons.radar, size: 20),
                  label: Text(l.scanAgain),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => LibraryActions.renewMetadata(context, library),
                  icon: const Icon(Icons.sync, size: 20),
                  label: Text(l.renewMetadata),
                ),
                LibraryMenuButton(library: library),
              ] else
                LibraryMenuButton(library: library),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.hairline)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [for (final t in tabs) tabButton(t)]),
            ),
          ),
        ],
      ),
    );
  }
}
