import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../dialogs/library_dialog.dart';
import '../l10n.dart';
import 'feedback.dart';

/// What can be started for a whole library. The result appears under the tasks.
abstract final class LibraryActions {
  static Future<void> scan(BuildContext context, Library library) {
    final state = AppScope.read(context);
    return attempt(context, () => state.scan(library), done: context.l10n.scanStarted(library.name), tasks: true);
  }

  /// Asks first: the server overwrites every field that is not locked.
  static Future<void> renewMetadata(BuildContext context, Library library) async {
    final state = AppScope.read(context);
    final l = context.l10n;
    final sure = await confirm(
      context,
      title: l.renewMetadataTitle,
      text: l.renewMetadataText(library.name),
      action: l.renewMetadata,
    );
    if (!sure || !context.mounted) return;
    await attempt(context, () => state.renewMetadata(library), done: l.renewMetadataStarted(library.name), tasks: true);
  }

  static void edit(BuildContext context, Library library) => showDialog<void>(
    context: context,
    builder: (_) => LibraryDialog(library: library),
  );

  static Future<void> remove(BuildContext context, Library library) async {
    final state = AppScope.read(context);
    final router = GoRouter.of(context);
    final l = context.l10n;
    final sure = await confirm(
      context,
      title: l.removeLibraryTitle(library.name),
      text: state.server == null ? l.removeLocalLibraryText : l.removeLibraryText,
      action: l.removeLibrary,
    );
    if (!sure || !context.mounted) return;
    if (await attempt(context, () => state.removeLibrary(library))) router.go('/libraries');
  }
}

/// Three dots with the actions of a library; nothing for users who may not start them.
class LibraryMenuButton extends StatelessWidget {
  const LibraryMenuButton({super.key, required this.library});

  final Library library;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    if (library.source == null || !state.canCreateLibraries) return const SizedBox.shrink();
    return MenuAnchor(
      menuChildren: [
        if (state.isAdmin) ...[
          MenuItemButton(
            leadingIcon: const Icon(Icons.radar),
            onPressed: () => LibraryActions.scan(context, library),
            child: Text(l.scanAgain),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.sync),
            onPressed: () => LibraryActions.renewMetadata(context, library),
            child: Text(l.renewMetadata),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.edit_outlined),
            onPressed: () => LibraryActions.edit(context, library),
            child: Text(l.edit),
          ),
        ],
        MenuItemButton(
          leadingIcon: const Icon(Icons.delete_outline),
          onPressed: () => LibraryActions.remove(context, library),
          child: Text(l.remove),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        tooltip: l.actionsFor(library.name),
        icon: const Icon(Icons.more_vert),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}
