import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/app_state.dart';
import 'l10n.dart';
import 'pages/admin_pages.dart';
import 'pages/auth_pages.dart';
import 'pages/book_page.dart';
import 'pages/home_page.dart';
import 'pages/libraries_page.dart';
import 'pages/library_page.dart';
import 'pages/message_page.dart';
import 'pages/reader_page.dart';
import 'pages/search_page.dart';
import 'pages/series_page.dart';
import 'pages/settings_pages.dart';
import 'pages/setup_page.dart';
import 'widget/shell.dart';

/// Every page has its own address, so links and reloads work in the browser.
GoRouter createRouter(AppState app, {String? initialLocation}) {
  int id(GoRouterState state) => int.tryParse(state.pathParameters['id'] ?? '') ?? -1;

  GoRoute page(String path, Widget Function(BuildContext context, GoRouterState state) build) => GoRoute(
    path: path,
    pageBuilder: (context, state) => NoTransitionPage(
      key: state.pageKey,
      child: Builder(builder: (context) => build(context, state)),
    ),
  );

  /// While the lists are still loading, an unknown id may just not be there yet.
  Widget missing(BuildContext context) => AppScope.of(context).isLoading
      ? const Center(child: CircularProgressIndicator())
      : MessagePage.notFound(context);

  GoRoute library(String path, LibraryTab tab) => page(path, (context, state) {
    final library = AppScope.of(context).library(id(state));
    return library == null ? missing(context) : LibraryPage(library: library, tab: tab);
  });

  GoRoute admin(String path, Widget child) => page(path, (context, _) {
    final state = AppScope.of(context);
    if (state.isAdmin) return child;
    if (state.isLoading) return const Center(child: CircularProgressIndicator());
    return MessagePage(title: context.l10n.adminsOnly, text: context.l10n.adminsOnlyText);
  });

  const outside = {'/servers', '/login', '/password-forget'};

  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: app,
    // without a setup there is only the setup, without a client only the choice of one
    redirect: (context, state) {
      final path = state.uri.path;
      final choosing = outside.contains(path) || path.startsWith('/servers/');
      return switch (app.phase) {
        AppPhase.starting => null,
        AppPhase.setup => path == '/setup' ? null : '/setup',
        AppPhase.signedOut when app.web => path == '/login' || path == '/password-forget' ? null : '/login',
        AppPhase.signedOut => choosing ? null : '/servers',
        // the web app has one server, the apps can add more at any time
        AppPhase.ready => path == '/setup' || (app.web && choosing) ? '/' : null,
      };
    },
    errorBuilder: (context, state) => Scaffold(body: MessagePage.notFound(context)),
    routes: [
      ShellRoute(
        builder: (context, state, child) => Shell(location: state.uri, child: child),
        routes: [
          page('/', (_, _) => const HomePage()),
          page('/libraries', (_, _) => const LibrariesPage()),
          library('/library/:id', LibraryTab.dashboard),
          library('/library/:id/all', LibraryTab.all),
          library('/library/:id/series', LibraryTab.series),
          page('/series/:id', (context, state) {
            final series = AppScope.of(context).series(id(state));
            return series == null ? missing(context) : SeriesPage(series: series);
          }),
          page('/book/:id', (context, state) {
            final book = AppScope.of(context).book(id(state));
            return book == null ? missing(context) : BookPage(key: ValueKey(book.id), book: book);
          }),
          page('/search', (_, state) => SearchPage(query: state.uri.queryParameters['q'] ?? '')),
          page('/tasks', (_, _) => const TasksPage()),
          admin('/users', const UsersPage()),
          page('/settings', (_, _) => const SettingsPage()),
          page('/settings/reader', (_, _) => const ReaderSettingsPage()),
          page('/settings/profile', (_, _) => const ProfilePage()),
          page('/settings/devices', (_, _) => const DevicesPage()),
          admin('/settings/general', const GeneralSettingsPage()),
          admin('/settings/metadata', const MetadataSettingsPage()),
          admin('/settings/mail', const MailSettingsPage()),
          admin('/settings/connections', const ConnectionsPage()),
        ],
      ),
      page('/setup', (_, _) => const SetupPage()),
      page('/servers', (_, _) => const ServersPage()),
      page('/servers/add/:provider', (context, state) {
        final provider = AccountProvider.values.where((p) => p.name == state.pathParameters['provider']).firstOrNull;
        return provider == null
            ? Scaffold(body: MessagePage.notFound(context))
            : AddProviderPage(provider: provider);
      }),
      page('/login', (_, _) => const LoginPage()),
      page('/password-forget', (_, _) => const ForgotPasswordPage()),
      page('/read/:id', (context, state) {
        final book = AppScope.of(context).book(id(state));
        return book == null ? Scaffold(body: missing(context)) : ReaderPage(key: ValueKey(book.id), book: book);
      }),
    ],
  );
}
