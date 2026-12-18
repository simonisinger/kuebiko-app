import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show PdfMode, Review;

import '../data/app_state.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'feedback.dart';

/// A file the server could not decide about: which book it is, or what kind of PDF.
class ReviewCard extends StatefulWidget {
  const ReviewCard({super.key, required this.review});

  final Review review;

  @override
  State<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<ReviewCard> {
  int _selected = 0;

  static const _providers = {'anilist': 'AniList', 'google_books': 'Google Books', 'openlibrary': 'OpenLibrary'};

  String _describe(Map candidate) {
    final date = candidate['release_date']?.toString() ?? '';
    return [
      '${candidate['author'] ?? ''}',
      if (date.length >= 4) date.substring(0, 4),
      ?_providers[candidate['source']],
    ].where((part) => part.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final review = widget.review;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final accent = KuebikoColors.of(context).accentText;
    final pdf = review.reason == 'pdf_mode';
    final library = state.library(review.task.library ?? -1);

    final choices = pdf
        ? [(l.pdfManga, l.pdfMangaHint, null), (l.pdfNovel, l.pdfNovelHint, null), (l.pdfKeep, l.pdfKeepHint, null)]
        : [
            for (final candidate in review.candidates.whereType<Map>())
              (
                '${candidate['title'] ?? candidate['series'] ?? '?'}',
                _describe(candidate),
                candidate['score'] is num ? '${((candidate['score'] as num) * 100).round()} %' : null,
              ),
          ];
    const modes = [PdfMode.manga, PdfMode.novel, PdfMode.keep];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            review.task.filename ?? state.book(review.task.book ?? -1)?.name ?? '',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (library != null) Text(l.inLibrary(library.name), style: text.bodySmall),
          if (pdf) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.pdfQuestion)),
          const SizedBox(height: 10),
          for (final (index, (title, details, score)) in choices.indexed)
            Semantics(
              selected: index == _selected,
              inMutuallyExclusiveGroup: true,
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(
                    index == _selected ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: index == _selected ? accent : null,
                  ),
                  title: Text(title),
                  subtitle: details.isEmpty ? null : Text(details),
                  trailing: score == null ? null : Text(score, style: text.titleSmall),
                  onTap: () => setState(() => _selected = index),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (choices.isNotEmpty)
                BusyButton(
                  onPressed: () => attempt(
                    context,
                    () => state.decide(
                      review,
                      candidate: pdf ? null : _selected,
                      pdfMode: pdf ? modes[_selected] : null,
                    ),
                  ),
                  label: pdf ? l.next : l.useMatch,
                ),
              OutlinedButton(
                onPressed: () => attempt(context, () => state.decide(review, reject: true)),
                child: Text(l.reject),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
