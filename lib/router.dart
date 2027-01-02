import 'dart:async';

import 'package:event/event.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'data/app_phase.dart';
import 'data/app_state.dart';
import 'data/models/book_sort.dart';
import 'l10n.dart';
import 'pages/admin/tasks_page.dart';
import 'pages/admin/users_page.dart';
import 'pages/series/following_page.dart';
import 'pages/auth/two_factor_page.dart';
import 'pages/author/author_page.dart';
import 'pages/auth/login_page.dart';
import 'pages/auth/forgot_password_page.dart';
import 'pages/auth/account_provider.dart';
import 'pages/auth/add_provider_page.dart';
import 'pages/auth/servers_page.dart';
import 'pages/book/book_page.dart';
import 'pages/library/home_page.dart';
import 'pages/library/libraries_page.dart';
import 'pages/library/library_tab.dart';
import 'pages/library/library_page.dart';
import 'pages/message_page.dart';
import 'pages/reader/reader_page.dart';
import 'pages/library/search_page.dart';
import 'pages/series/series_page.dart';
import 'pages/settings/general_settings_page.dart';
import 'pages/settings/settings_page.dart';
import 'pages/settings/reader_settings_page.dart';
import 'pages/settings/profile_page.dart';
import 'pages/settings/devices_page.dart';
import 'pages/settings/metadata_settings_page.dart';
import 'pages/settings/mail_settings_page.dart';
import 'pages/settings/connections_page.dart';
import 'pages/admin/setup_page.dart';
import 'widget/common/loaded.dart';
import 'widget/shell/shell.dart';

/// Every page has its own address, so links and reloads work in the browser.
GoRouter createRouter(AppState app, {String? initialLocation}) {
  final AppState appState = GetIt.instance<AppState>();
  int id(GoRouterState state) => int.tryParse(state.pathParameters['id'] ?? '') ?? -1;

  GoRoute page(String path, Widget Function(BuildContext context, GoRouterState state) build) => GoRoute(
    path: path,
    pageBuilder: (context, state) => NoTransitionPage(
      key: state.pageKey,
      child: Builder(builder: (context) => build(context, state)),
    ),
  );

  /// The page of [find], at once when its id is known. While the lists are still loading, an unknown id may just not
  /// be there yet: it is looked for again once [until] or a failed loading came, then it is there or not found.
  Widget found(BuildContext context, Widget? Function() find, Event until) {
    if (find() case final page?) return page;
    if (!appState.isLoading) return MessagePage.notFound(context);
    return Loaded<bool>(
      // made when Loaded asks for it, so only one wait per page
      load: () => _next([until, appState.listsFailedEvent]),
      builder: (context, _, _) => find() ?? MessagePage.notFound(context),
    );
  }

  GoRoute library(String path, LibraryTab tab) => page(path, (context, state) {
    final sort = BookSort.parse(state.uri.queryParameters['sort']);
    Set<String> keys(String name) =>
        {...?state.uri.queryParameters[name]?.split(',').map((key) => key.trim()).where((key) => key.isNotEmpty)};
    final descending = switch (state.uri.queryParameters['order']) {
      'desc' => true,
      'asc' => false,
      _ => null,
    };
    return found(context, () => switch (appState.library(id(state))) {
      final library? => LibraryPage(
        library: library,
        tab: tab,
        sort: sort,
        descending: descending,
        genres: keys('genre'),
        tags: keys('tag'),
        unassigned: state.uri.queryParameters['none'] == '1',
      ),
      null => null,
    }, appState.booksLoadedEvent);
  });

  GoRoute admin(String path, Widget child) => page(path, (context, _) {
    Widget show(BuildContext context) => appState.isAdmin
        ? child
        : MessagePage(title: context.l10n.adminsOnly, text: context.l10n.adminsOnlyText);
    // whether the user is an admin is known with the user
    if (appState.user != null || !appState.isLoading) return show(context);
    return Loaded<bool>(
      load: () => _next([appState.currentUserChangedEvent, appState.listsFailedEvent]),
      builder: (context, _, _) => show(context),
    );
  });

  const outside = {'/servers', '/login', '/password-forget'};

  return GoRouter(
    initialLocation: initialLocation,
    // without a setup there is only the setup, without a client only the choice of one
    redirect: (context, state) {
      final path = state.uri.path;
      final choosing = outside.contains(path) || path.startsWith('/servers/');
      return switch (app.phase) {
        AppPhase.starting => null,
        AppPhase.setup => path == '/setup' ? null : '/setup',
        AppPhase.signedOut when app.onlyOwnInstance => path == '/login' || path == '/password-forget' ? null : '/login',
        AppPhase.signedOut => choosing ? null : '/servers',
        // the web app has one server, the apps can add more at any time
        AppPhase.ready => path == '/setup' || (app.onlyOwnInstance && choosing) ? '/' : null,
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
          library('/library/:id/authors', LibraryTab.authors),
          library('/library/:id/genres', LibraryTab.genres),
          page('/library/:id/authors/:author', (context, state) => found(context, () => switch (appState.library(id(state))) {
            final library? => AuthorPage(
              library: library,
              authorKey: state.pathParameters['author'] ?? '~',
              elsewhere: state.uri.queryParameters['tab'] == 'elsewhere',
            ),
            null => null,
          }, appState.booksLoadedEvent)),
          // the series come after the books
          page('/series/:id', (context, state) => found(context, () => switch (appState.series(id(state))) {
            final series? => SeriesPage(series: series),
            null => null,
          }, appState.listsLoadedEvent)),
          page('/book/:id', (context, state) => found(context, () => switch (appState.book(id(state))) {
            final book? => BookPage(key: ValueKey(book.id), book: book),
            null => null,
          }, appState.booksLoadedEvent)),
          page('/following', (_, _) => const FollowingPage()),
          page('/search', (_, state) => SearchPage(query: state.uri.queryParameters['q'] ?? '')),
          page('/tasks', (_, _) => const TasksPage()),
          admin('/users', const UsersPage()),
          page('/settings', (_, _) => const SettingsPage()),
          page('/settings/reader', (_, _) => const ReaderSettingsPage()),
          page('/settings/profile', (_, _) => const ProfilePage()),
          page('/settings/devices', (_, _) => const DevicesPage()),
          page('/settings/two-factor', (_, _) => const TwoFactorPage()),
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
        final page = found(context, () => switch (appState.book(id(state))) {
          final book? => ReaderPage(key: ValueKey(book.id), book: book, continued: state.uri.queryParameters['continued'] == '1'),
          null => null,
        }, appState.booksLoadedEvent);
        // outside the shell: waiting and "not found" need a page of their own
        return page is ReaderPage ? page : Scaffold(body: page);
      }),
    ],
  );
}

/// Completes with the first of [events], which are left again then.
Future<bool> _next(List<Event> events) {
  final done = Completer<bool>();
  late final void Function(dynamic) once;
  once = (_) {
    for (final event in events) {
      event.unsubscribe(once);
    }
    if (!done.isCompleted) done.complete(true);
  };
  for (final event in events) {
    event.subscribe(once);
  }
  return done.future;
}
