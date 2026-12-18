import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show Formats;

import '../data/app_state.dart';
import '../data/models.dart';
import '../dialogs/edit_dialog.dart';
import '../generated/i18n/app_localizations.dart';
import '../l10n.dart';
import '../vendors/local/model/client.dart';
import 'feedback.dart';

extension FormatLabel on Formats {
  String get label => name.toUpperCase();
}

/// What can be done with a book. The menu of the cards and the buttons of the book page share it.
/// What a provider does not support is left out.
abstract final class BookActions {
  static void read(BuildContext context, Book book) => context.push('/read/${book.id}');

  static void edit(BuildContext context, Book book) => showDialog<void>(
    context: context,
    builder: (_) => EditDialog(book: book),
  );

  static Future<void> download(BuildContext context, Book book, Formats format) {
    final state = AppScope.read(context);
    final l = context.l10n;
    say(context, l.downloadStarted(book.name));
    return attempt(context, () => state.download(book, format), done: l.downloadDone(book.name));
  }

  static Future<void> convert(BuildContext context, Book book, Formats format) {
    final state = AppScope.read(context);
    final l = context.l10n;
    say(context, l.convertStarted(book.name, format.label), tasks: true);
    return attempt(context, () => state.convert(book, format), done: l.convertDone(book.name, format.label));
  }

  static Future<void> removeFromDevice(BuildContext context, Book book) {
    final state = AppScope.read(context);
    return attempt(context, () => state.removeFromDevice(book), done: context.l10n.removedFromDevice(book.name));
  }

  static Future<void> renewMetadata(BuildContext context, Book book) {
    final state = AppScope.read(context);
    return attempt(
      context,
      () => state.renewMetadataOf(book),
      done: context.l10n.renewMetadataStarted(book.name),
      tasks: true,
    );
  }

  /// Returns whether the book is gone.
  static Future<bool> delete(BuildContext context, Book book) async {
    final state = AppScope.read(context);
    final l = context.l10n;
    final local = state.client is LocalClient;
    final sure = await confirm(
      context,
      title: l.deleteTitle(book.name),
      text: local ? l.deleteLocalText : l.deleteServerText,
      action: local ? l.delete : l.deleteOnServer,
    );
    if (!sure || !context.mounted) return false;
    return attempt(context, () => state.deleteBook(book), done: l.deleted(book.name));
  }

  static bool canDownload(AppState state) => state.server != null;
  static bool canDelete(AppState state) => state.isAdmin || state.client is LocalClient;

  /// Local books live on this device, there is no other copy to go back to.
  static bool canRemoveFromDevice(AppState state, Book book) => book.isStored && state.client is! LocalClient;

  static List<Widget> downloadItems(BuildContext context, Book book) => [
    for (final format in book.formats)
      MenuItemButton(onPressed: () => download(context, book, format), child: Text(format.label)),
  ];

  static List<Widget> convertItems(BuildContext context, Book book) => [
    for (final format in book.convertible)
      MenuItemButton(
        onPressed: () => convert(context, book, format),
        child: Text(context.l10n.convertTo(format.label)),
      ),
  ];

  static List<Widget> menu(BuildContext context, Book book) {
    final state = AppScope.of(context);
    final l = context.l10n;
    return [
      MenuItemButton(
        leadingIcon: const Icon(Icons.menu_book_outlined),
        onPressed: () => read(context, book),
        child: Text(readLabel(l, book)),
      ),
      if (canDownload(state) && book.formats.isNotEmpty)
        SubmenuButton(
          leadingIcon: const Icon(Icons.download_outlined),
          menuChildren: downloadItems(context, book),
          child: Text(l.download),
        ),
      if (state.canConvert && book.convertible.isNotEmpty)
        SubmenuButton(
          leadingIcon: const Icon(Icons.swap_horiz),
          menuChildren: convertItems(context, book),
          child: Text(l.convert),
        ),
      if (state.isAdmin) ...[
        MenuItemButton(
          leadingIcon: const Icon(Icons.edit_outlined),
          onPressed: () => edit(context, book),
          child: Text(l.editMetadata),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.sync),
          onPressed: () => renewMetadata(context, book),
          child: Text(l.renewMetadata),
        ),
      ],
      if (canRemoveFromDevice(state, book))
        MenuItemButton(
          leadingIcon: const Icon(Icons.phonelink_erase),
          onPressed: () => removeFromDevice(context, book),
          child: Text(l.removeFromDevice),
        ),
      if (canDelete(state))
        MenuItemButton(
          leadingIcon: const Icon(Icons.delete_outline),
          onPressed: () => delete(context, book),
          child: Text(state.client is LocalClient ? l.delete : l.deleteOnServer),
        ),
    ];
  }

  /// The same on a phone: nested menus do not fit there, so every format is a line of its own.
  static Future<void> sheet(BuildContext context, Book book) {
    final state = AppScope.read(context);
    final l = context.l10n;
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      builder: (sheet) {
        Widget entry(IconData icon, String label, void Function() action) => ListTile(
          leading: Icon(icon),
          title: Text(label),
          onTap: () {
            Navigator.pop(sheet);
            action();
          },
        );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(book.name, style: Theme.of(context).textTheme.titleLarge),
                  subtitle: book.author.isEmpty ? null : Text(book.author),
                ),
                entry(Icons.menu_book_outlined, readLabel(l, book), () => read(context, book)),
                if (canDownload(state))
                  for (final f in book.formats)
                    entry(Icons.download_outlined, l.downloadAs(f.label), () => download(context, book, f)),
                if (state.canConvert)
                  for (final f in book.convertible)
                    entry(Icons.swap_horiz, l.convertTo(f.label), () => convert(context, book, f)),
                if (state.isAdmin) ...[
                  entry(Icons.edit_outlined, l.editMetadata, () => edit(context, book)),
                  entry(Icons.sync, l.renewMetadata, () => renewMetadata(context, book)),
                ],
                if (canRemoveFromDevice(state, book))
                  entry(Icons.phonelink_erase, l.removeFromDevice, () => removeFromDevice(context, book)),
                if (canDelete(state))
                  entry(
                    Icons.delete_outline,
                    state.client is LocalClient ? l.delete : l.deleteOnServer,
                    () => delete(context, book),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  static String readLabel(AppLocalizations l, Book book) => book.isFinished
      ? l.readAgain
      : book.isReading
      ? l.continueReading
      : l.read;
}
