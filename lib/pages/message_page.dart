import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n.dart';

/// A page without content: says what is missing and what to do next.
class MessagePage extends StatelessWidget {
  const MessagePage({super.key, required this.title, required this.text, this.homeButton = false, this.action});

  /// For addresses that lead nowhere.
  static Widget notFound(BuildContext context) =>
      MessagePage(title: context.l10n.notFoundTitle, text: context.l10n.notFoundText, homeButton: true);

  final String title;
  final String text;
  final bool homeButton;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final action =
        this.action ??
        (homeButton ? FilledButton(onPressed: () => context.go('/'), child: Text(context.l10n.toHome)) : null);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, textAlign: TextAlign.center, style: theme.titleLarge),
              const SizedBox(height: 8),
              Text(text, textAlign: TextAlign.center, style: theme.bodyMedium),
              if (action != null) ...[const SizedBox(height: 20), action],
            ],
          ),
        ),
      ),
    );
  }
}

/// The large title at the top of a page.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(child: Text(title, style: Theme.of(context).textTheme.headlineMedium)),
      if (trailing != null) ...[const SizedBox(width: 8), trailing!],
    ],
  );
}
