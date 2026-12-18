import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../dialogs/upload_dialog.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';

/// The frame of all pages: side menu, search, upload and account.
class Shell extends StatelessWidget {
  const Shell({super.key, required this.location, required this.child});

  final Uri location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final compact = Dimens.isCompact(context);
    final menu = SideMenu(path: location.path);
    final page = Column(
      children: [
        _TopBar(location: location, compact: compact),
        Expanded(child: child),
      ],
    );

    return Scaffold(
      drawer: compact ? Drawer(width: Dimens.sidebar + 24, shape: const RoundedRectangleBorder(), child: menu) : null,
      body: SafeArea(
        bottom: false,
        child: compact
            ? page
            : Row(
                children: [
                  SizedBox(width: Dimens.sidebar, child: menu),
                  Expanded(child: page),
                ],
              ),
      ),
    );
  }
}

class _TopBar extends StatefulWidget {
  const _TopBar({required this.location, required this.compact});

  final Uri location;
  final bool compact;

  @override
  State<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<_TopBar> {
  late final _search = TextEditingController(
    text: widget.location.path == '/search' ? widget.location.queryParameters['q'] : null,
  );

  @override
  void didUpdateWidget(_TopBar old) {
    super.didUpdateWidget(old);
    // leaving the search by the menu empties the field
    if (old.location != widget.location && widget.location.path != '/search') _search.clear();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// The library the page belongs to; uploads go there, so there is no "+" elsewhere.
  Library? _library(AppState state) => !state.canUpload
      ? null
      : switch (widget.location.pathSegments) {
          ['library', final id, ...] => state.library(int.tryParse(id) ?? -1),
          ['series', final id] => state.library(state.series(int.tryParse(id))?.libraryId ?? -1),
          _ => null,
        };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final name = state.user is Object && state.server != null ? state.user!.name : state.clientName ?? '';
    final scheme = Theme.of(context).colorScheme;
    final dark = state.themeMode == ThemeMode.dark;

    final search = TextField(
      controller: _search,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        hintText: l.searchHint,
        prefixIcon: Icon(Icons.search, size: 20),
        contentPadding: EdgeInsets.symmetric(vertical: 12),
      ),
      onChanged: (text) => context.go(Uri(path: '/search', queryParameters: {'q': text}).toString()),
    );

    final account = MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          onPressed: () => state.setThemeMode(dark ? ThemeMode.light : ThemeMode.dark),
          child: Text(dark ? l.lightDesign : l.darkDesign),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.settings_outlined),
          onPressed: () => context.go('/settings'),
          child: Text(l.settings),
        ),
        if (state.web)
          MenuItemButton(
            leadingIcon: const Icon(Icons.logout),
            onPressed: () => state.remove(state.clientName!),
            child: Text(l.logout),
          )
        else
          MenuItemButton(
            leadingIcon: const Icon(Icons.dns_outlined),
            onPressed: () => context.go('/servers'),
            child: Text(l.serverSelection),
          ),
      ],
      builder: (context, menu, _) => IconButton(
        tooltip: l.accountOf(name),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: CircleAvatar(
          radius: 17,
          backgroundColor: scheme.secondaryContainer,
          foregroundColor: scheme.onSecondaryContainer,
          child: Text(
            name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );

    return Container(
      height: Dimens.topBar,
      padding: EdgeInsets.symmetric(horizontal: widget.compact ? 8 : 32),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: KuebikoColors.of(context).hairline)),
      ),
      child: Row(
        children: [
          if (widget.compact)
            IconButton(
              tooltip: l.menu,
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: search),
            ),
          ),
          const SizedBox(width: 12),
          if (_library(state) case final library?)
            IconButton.filled(
              tooltip: l.uploadTo(library.name),
              style: IconButton.styleFrom(
                fixedSize: const Size(44, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.add),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => UploadDialog(library: library),
              ),
            ),
          const SizedBox(width: 8),
          account,
        ],
      ),
    );
  }
}

class SideMenu extends StatelessWidget {
  const SideMenu({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final colors = KuebikoColors.of(context);
    Widget entry(IconData icon, String label, String target) =>
        _Entry(icon: icon, label: label, target: target, selected: path == target);

    return Material(
      color: colors.sidebar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 22),
            child: Text(
              'Kuebiko',
              style: TextStyle(
                fontFamily: 'Roboto Condensed',
                fontWeight: FontWeight.w700,
                fontSize: 26,
                color: colors.sidebarText,
              ),
            ),
          ),
          if (!state.web)
            _Entry(
              icon: Icons.dns_outlined,
              label: state.clientName ?? l.serverSelection,
              target: '/servers',
              selected: path.startsWith('/servers'),
            ),
          entry(Icons.home_outlined, l.home, '/'),
          if (state.hasLibraries) entry(Icons.local_library_outlined, l.libraries, '/libraries'),
          if (!state.hasLibraries && state.hasSeries) entry(Icons.auto_stories_outlined, l.series, '/library/0/series'),
          if (state.hasLibraries) _Heading(l.pinned),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            proxyDecorator: (child, _, _) =>
                Material(color: Brand.shadow, elevation: 8, borderRadius: BorderRadius.circular(8), child: child),
            onReorderItem: (from, to) => state.movePinned(state.pinned[from], to),
            children: [
              for (final (index, library) in state.pinned.indexed)
                _Entry(
                  key: ValueKey(library.id),
                  icon: Icons.collections_bookmark_outlined,
                  label: library.name,
                  target: '/library/${library.id}',
                  selected: path == '/library/${library.id}' || path.startsWith('/library/${library.id}/'),
                  dragIndex: index,
                  onUnpin: () => state.togglePin(library),
                ),
            ],
          ),
          if (state.hasLibraries && state.pinned.isEmpty && !state.isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                l.pinHint,
                style: TextStyle(color: colors.sidebarText.withValues(alpha: .75), fontSize: 13, height: 1.35),
              ),
            ),
          _Heading(l.management),
          if (state.server != null || state.uploads.isNotEmpty) entry(Icons.task_alt, l.tasks, '/tasks'),
          if (state.isAdmin) entry(Icons.group_outlined, l.users, '/users'),
          _Entry(
            icon: Icons.settings_outlined,
            label: l.settings,
            target: '/settings',
            selected: path.startsWith('/settings'),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 22, 12, 6),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: KuebikoColors.of(context).sidebarText.withValues(alpha: .7),
      ),
    ),
  );
}

class _Entry extends StatefulWidget {
  const _Entry({
    super.key,
    required this.icon,
    required this.label,
    required this.target,
    required this.selected,
    this.dragIndex,
    this.onUnpin,
  });

  final IconData icon;
  final String label;
  final String target;
  final bool selected;

  /// Position among the pinned libraries, which can be moved.
  final int? dragIndex;
  final VoidCallback? onUnpin;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = KuebikoColors.of(context);
    final compact = Dimens.isCompact(context);
    final dragIndex = widget.dragIndex;
    final row = Row(
      children: [
        const SizedBox(width: 12),
        // pointing at a pinned library turns its icon into a handle
        if (dragIndex != null && _hovered && !compact)
          ReorderableDragStartListener(
            index: dragIndex,
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: Tooltip(
                message: context.l10n.dragToMove,
                child: const Icon(Icons.drag_indicator, size: 21, color: Brand.shadow2),
              ),
            ),
          )
        else
          Icon(widget.icon, size: 21, color: widget.selected ? colors.sidebarText : Brand.shadow2),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.sidebarText,
              fontSize: 15,
              fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        if (widget.onUnpin != null)
          Opacity(
            opacity: _hovered || compact ? 1 : 0,
            child: IconButton(
              tooltip: context.l10n.unpinNamed(widget.label),
              iconSize: 17,
              color: Brand.shadow2,
              icon: const Icon(Icons.push_pin),
              onPressed: widget.onUnpin,
            ),
          ),
      ],
    );

    final entry = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: widget.selected ? colors.sidebarActive : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            hoverColor: Brand.shadow2.withValues(alpha: .14),
            focusColor: Brand.shadow2.withValues(alpha: .28),
            onTap: () {
              Scaffold.maybeOf(context)?.closeDrawer();
              context.go(widget.target);
            },
            child: SizedBox(height: 44, child: row),
          ),
        ),
      ),
    );
    // with a finger: hold, then move
    return dragIndex != null && compact ? ReorderableDelayedDragStartListener(index: dragIndex, child: entry) : entry;
  }
}
