import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'data/app_phase.dart';
import 'data/app_state.dart';
import 'data/app_scope.dart';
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

  /// While the lists are still loading, an unknown id may just not be there yet.
  Widget missing(BuildContext context) => GetIt.instance<AppState>().isLoading
      ? const Center(child: CircularProgressIndicator())
      : MessagePage.notFound(context);

  GoRoute library(String path, LibraryTab tab) => page(path, (context, state) {
    final library = GetIt.instance<AppState>().library(id(state));
    final sort = BookSort.parse(state.uri.queryParameters['sort']);
    Set<String> keys(String name) =>
        {...?state.uri.queryParameters[name]?.split(',').map((key) => key.trim()).where((key) => key.isNotEmpty)};
    final descending = switch (state.uri.queryParameters['order']) {
      'desc' => true,
      'asc' => false,
      _ => null,
    };
    return library == null
        ? missing(context)
        : LibraryPage(
            library: library,
            tab: tab,
            sort: sort,
            descending: descending,
            genres: keys('genre'),
            tags: keys('tag'),
            unassigned: state.uri.queryParameters['none'] == '1',
          );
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
        AppPhase.signedOut when app.onlyOwnInstance => path == '/login' || path == '/password-forget' ? null : '/login',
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
          library('/library/:id/authors', LibraryTab.authors),
          library('/library/:id/genres', LibraryTab.genres),
          page('/library/:id/authors/:author', (context, state) {
            final library = appState.library(id(state));
            return library == null
                ? missing(context)
                : AuthorPage(
                    library: library,
                    authorKey: state.pathParameters['author'] ?? '~',
                    elsewhere: state.uri.queryParameters['tab'] == 'elsewhere',
                  );
          }),
          page('/series/:id', (context, state) {
            final series = appState.series(id(state));
            return series == null ? missing(context) : SeriesPage(series: series);
          }),
          page('/book/:id', (context, state) {
            final book = appState.book(id(state));
            return book == null ? missing(context) : BookPage(key: ValueKey(book.id), book: book);
          }),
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
        final book = AppScope.of(context).book(id(state));
        return book == null
            ? Scaffold(body: missing(context))
            : ReaderPage(key: ValueKey(book.id), book: book, continued: state.uri.queryParameters['continued'] == '1');
      }),
    ],
  );
}
