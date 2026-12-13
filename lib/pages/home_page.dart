import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/app_state.dart';
import '../l10n.dart';
import '../widget/feedback.dart';
import '../widget/shelf.dart';
import 'message_page.dart';

/// The start page: reading goes on across all libraries, then come the rows of each library.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    if (state.books.isEmpty) {
      if (state.error != null) return ErrorPanel(error: state.error!, onRetry: state.load);
      if (state.isLoading) return const Center(child: CircularProgressIndicator());
      return MessagePage(
        title: l.emptyTitle,
        text: state.hasLibraries ? (state.canUpload ? l.emptyUploadText : l.emptyText) : l.emptySeriesText,
        action: FilledButton(
          onPressed: () => context.go(state.hasLibraries ? '/libraries' : '/library/0/series'),
          child: Text(state.hasLibraries ? l.libraries : l.series),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: state.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 20, bottom: 32),
        children: [
          Shelf(title: l.continueReading, books: state.continueReading()),
          Shelf(title: l.upNext, books: state.nextVolumes()),
          for (final library in state.libraries) ...[
            Shelf(
              title: l.addedIn(library.name),
              books: state.recentlyAdded(library.id),
              link: '/library/${library.id}',
            ),
            Shelf(
              title: l.releasedIn(library.name),
              books: state.recentlyReleased(library.id),
              link: '/library/${library.id}',
            ),
          ],
          Shelf(title: l.suggestions, books: state.suggestions()),
          Shelf(title: l.readAgain, books: state.finished()),
        ],
      ),
    );
  }
}
