import 'dart:math';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:kuebiko_client/kuebiko_client.dart';
import 'package:kuebiko_web_client/cache/storage.dart';
import 'package:kuebiko_web_client/data/app_phase.dart';
import 'package:kuebiko_web_client/data/app_state.dart';
import 'package:kuebiko_web_client/main.dart';
import 'package:kuebiko_web_client/services/client/client_service.dart';
import 'package:kuebiko_web_client/services/passkey/passkey.dart';
import 'package:kuebiko_web_client/services/storage/memory_file_store.dart';
import 'package:kuebiko_web_client/services/storage/storage.dart';
import 'package:version/version.dart';

/// A Kuebiko server in memory. It records what the app sends in [calls].
class FakeServer extends KuebikoClient {
  /// The followed series, the latest last (#31).
  final Map<FakeSeries, SeriesFollow> followed = {};
  bool followOnRead = true;

  /// The notifications (#19), the latest first; whether mails are wanted and possible.
  final List<KuebikoNotification> notificationList = [];
  bool emailNotifications = false;
  bool mailAvailable = true;

  /// Releases in shops (#32), and whether announcements are wanted.
  final List<Release> releaseList = [];

  /// Volumes that are not on the server, per series id (#69).
  final Map<int, List<MissingVolume>> missingVolumes = {};
  bool announcements = false;

  @override
  Releases get releases => FakeReleases(this);

  /// Two-factor login of the account (#20).
  bool totp = false;
  final List<String> twoFactorCalls = [];

  @override
  TwoFactor get twoFactor => FakeTwoFactor(this);

  /// Passkeys of the account (#21).
  final List<Passkey> passkeyList = [];
  final List<Map> registeredCredentials = [];

  @override
  Passkeys get passkeys => FakePasskeys(this);

  @override
  Follows get follows => FakeFollows(this);

  @override
  Notifications get notifications => FakeNotifications(this);

  /// The AniList account of the user (#17); null while not linked.
  String? anilistAccount;

  /// The MangaBaka account of the user (#76); null while not linked.
  String? mangabakaAccount;

  /// Linked with a personal token before OAuth (#51).
  bool mangabakaPersonalToken = false;
  bool anilistSync = true;

  /// The aniSearch account of the user (#35); null while not linked.
  String? anisearchAccount;
  bool anisearchTo = true;
  bool anisearchFrom = true;
  bool mangabakaTo = true;
  bool mangabakaFrom = true;
  final List<String> accountCalls = [];

  @override
  AccountLinks get accountLinks => FakeAccountLinks(this);

  FakeServer({this.admin = true, Set<int> readOnly = const {}})
    : super(
        KuebikoConfig(
          appName: 'Test',
          appVersion: Version(1, 0, 0),
          baseUrl: Uri.parse('https://books.example.org'),
          deviceName: 'test',
        ),
      ) {
    libraries = [
      FakeLibrary(this, 1, 'Light Novels', 'novels', canUpload: !readOnly.contains(1)),
      FakeLibrary(this, 2, 'Manga', 'manga', canUpload: !readOnly.contains(2)),
    ];
    for (final (index, (name, author, volumes, library, type)) in const [
      ('Laternen', 'Mio Hanabara', 4, 0, BookType.lightNovel),
      ('Nordlicht', 'Jonna Falk', 2, 0, BookType.lightNovel),
      ('Kupferkatze', 'Tsubaki Oda', 3, 1, BookType.manga),
    ].indexed) {
      final series = FakeSeries(this, '${index + 1}', name, author, libraries[library]);
      allSeries.add(series);
      for (var volume = 1; volume <= volumes; volume++) {
        books.add(
          FakeBook(this, books.length + 1, '$name $volume', libraries[library])
            ..details.addAll({
              'author': author,
              'series': series,
              'number_of_volume': volume,
              'type': type.value,
              'language': 'de',
              'release_date': '2024-0$volume-01',
              'genre': ['Fantasy'],
              'locked': <String>[],
            }),
        );
      }
    }
    books[0].page = 100; // finished
    books[0].details['isbn'] = '978-3-7704-4308-7';
    books[2].page = 42; // being read
  }

  final bool admin;
  late final List<FakeLibrary> libraries;
  final List<FakeSeries> allSeries = [];
  final List<FakeBook> books = [];
  final List<String> calls = [];
  late final List<User> accounts = [
    FakeUser(this, 1, 'azusa', 'azusa@example.org', [admin ? User.roleAdmin : User.roleUser]),
    FakeUser(this, 2, 'mika', 'mika@example.org', [User.roleUser], libraries: [1]),
  ];
  late final FakeSettings settings = FakeSettings(this);

  /// Set to let every request that changes something fail.
  Object? failure;

  void call(String text) {
    if (failure != null) throw failure!;
    calls.add(text);
  }

  @override
  CacheController get cacheController => FakeCaches(this);

  @override
  Settings getSettings() => settings;

  @override
  Future<List<Library>> getLibraries() async => libraries;

  @override
  Future<List<Book>> getBooks(BookSorting sorting, SortingDirection direction) async =>
      direction == SortingDirection.desc ? books.reversed.toList() : [...books];

  @override
  Future<List<Series>> getAllSeries() async => allSeries;

  @override
  Future<User> currentUser() async => accounts.first;

  @override
  Future<List<User>> getUsers() async => accounts;

  @override
  Future<User> createUser(
    String email,
    String name,
    String password,
    List<String> role, [
    String? a,
    String? b,
    List<int>? libraries,
    List<int>? uploads,
  ]) async {
    call(
      'createUser $name $email $role${libraries == null || libraries.isEmpty ? '' : ' $libraries'}'
      '${uploads == null || uploads.isEmpty ? '' : ' upload $uploads'}',
    );
    final user = FakeUser(this, accounts.length + 1, name, email, role);
    accounts.add(user);
    return user;
  }

  @override
  Future<List<String>> getFolderContent([String? path]) async => ['.kuebiko', 'novels', 'manga', 'new'];

  @override
  Future<Library> createLibrary(String name, String path, {bool fetchDetails = false, bool adultContent = false}) async {
    call('createLibrary $name $path${fetchDetails ? ' fetch' : ''}${adultContent ? ' adult' : ''}');
    final library = FakeLibrary(this, libraries.length + 1, name, path);
    libraries.add(library);
    return library;
  }

  @override
  Future<List<Device>> devices() async => [
    Device(id: 1, client: getConfig().userAgent, created: DateTime(2026, 12)),
    Device(id: 2, client: 'Old phone', created: DateTime(2026, 6)),
  ];

  @override
  Future<void> delete() async => call('logout');
}

class FakeCaches implements CacheController {
  FakeCaches(this.server);

  final FakeServer server;

  @override
  LibraryCache get libraryCache => _LibraryCache(server);

  @override
  SeriesCache get seriesCache => throw UnimplementedError();
}

class _LibraryCache implements LibraryCache {
  _LibraryCache(this.server);

  final FakeServer server;

  @override
  List<Library> getAll() => server.libraries;

  @override
  Future<Library> getById(String id) async => server.libraries.firstWhere((l) => '${l.id}' == id);

  @override
  Future<void> update() async {}
}

class FakeLibrary extends KuebikoLibrary {
  FakeLibrary(this.server, int id, String name, String path, {super.canUpload})
    : super(id, name, path, FakeCaches(server), server.client);

  final FakeServer server;

  Task _task(JobType type) => Task(id: '$type', type: type, status: JobStatus.waiting, library: id);

  @override
  Future<List<Series>> series() async => server.allSeries.where((s) => s.library == this).toList();

  /// Like the server: the genres of the books count for their series; spellings are not merged here.
  @override
  Future<LibraryTerms> terms() async {
    final works = <String, (Set<int>, Set<int>)>{};
    final assigned = <String>{};
    final all = <String>{};
    for (final book in server.books.where((b) => b.library == this)) {
      final series = book.details['series'] as FakeSeries?;
      final work = series == null ? 'b${book.id}' : 's${series.id}';
      all.add(work);
      for (final genre in (book.details['genre'] as List?) ?? const []) {
        final (inSeries, singles) = works.putIfAbsent('$genre', () => (<int>{}, <int>{}));
        series == null ? singles.add(book.id) : inSeries.add(int.parse(series.id));
        assigned.add(work);
      }
    }
    final names = works.keys.toList()..sort();
    final rest = all.difference(assigned);
    return LibraryTerms(
      genres: [
        for (final name in names)
          LibraryTerm(
            name: name,
            key: name.toLowerCase(),
            seriesIds: works[name]!.$1.toList(),
            bookIds: works[name]!.$2.toList(),
          ),
      ],
      tags: const [],
      unassignedSeriesIds: [for (final w in rest) if (w.startsWith('s')) int.parse(w.substring(1))],
      unassignedBookIds: [for (final w in rest) if (w.startsWith('b')) int.parse(w.substring(1))],
    );
  }

  /// AniList knows one more work of Mio Hanabara (#67).
  @override
  Future<List<AuthorWork>> authorWorks(String key) async => [
    if (key == 'mio hanabara')
      AuthorWork(anilistId: 99, title: 'Sternenwind', url: 'https://anilist.co/manga/99', role: 'Story & Art'),
  ];

  /// Like the server, but one author per field.
  @override
  Future<List<LibraryAuthor>> authors() async {
    final found = <String, (Set<int>, Set<int>, int)>{};
    for (final book in server.books.where((b) => b.library == this)) {
      final author = (book.details['author'] as String?) ?? '';
      final (series, singles, count) = found[author] ?? (<int>{}, <int>{}, 0);
      final inSeries = book.details['series'] as FakeSeries?;
      inSeries == null ? singles.add(book.id) : series.add(int.parse(inSeries.id));
      found[author] = (series, singles, count + 1);
    }
    final names = found.keys.toList()..sort((a, b) => a.isEmpty ? 1 : b.isEmpty ? -1 : a.compareTo(b));
    return [
      for (final name in names)
        LibraryAuthor(
          name: name.isEmpty ? null : name,
          key: name.toLowerCase(),
          seriesIds: found[name]!.$1.toList(),
          bookIds: found[name]!.$2.toList(),
          bookCount: found[name]!.$3,
          // AniList knows one of them with a picture
          image: name == 'Mio Hanabara' ? '/v1/anilist/people/7/image' : null,
          httpClient: name == 'Mio Hanabara' ? server.client : null,
        ),
    ];
  }

  @override
  Future<Task> scan() async {
    server.call('scan $name');
    return _task(JobType.scan);
  }

  @override
  Future<Task> renewMetadata() async {
    server.call('renewMetadata $name');
    return _task(JobType.metadataRefresh);
  }

  @override
  Future<void> update() async => server.call('updateLibrary $name $path');

  @override
  Future<void> delete() async {
    server.call('deleteLibrary $name');
    server.libraries.remove(this);
    server.books.removeWhere((b) => b.library == this);
    server.allSeries.removeWhere((s) => s.library == this);
  }
}

class FakeSeries extends KuebikoSeries {
  FakeSeries(this.server, String id, String name, String author, this.library)
    : super(id, name, author, '', null, '', 'de', '', null, '', [], FakeCaches(server), server.client);

  final FakeServer server;
  final FakeLibrary library;

  @override
  Future<List<Book>> books(BookSorting sorting, SortingDirection direction) async =>
      server.books.where((b) => b.details['series'] == this).toList();

  @override
  Future<void> delete() async {
    server.call('deleteSeries $id');
    server.allSeries.remove(this);
    server.books.removeWhere((b) => b.details['series'] == this);
  }

  @override
  Future<void> update() async => server.call('updateSeries $id $name $locked');

  @override
  Future<Uint8List?> cover({int? maxWidth, int? maxHeight}) async {
    server.call('seriesCover $id');
    return null;
  }

  /// What the server knows about the series (#29); none unless a test sets it.
  SeriesDetails? detailsData;
  SeriesSuggestions? suggestionsData;
  List<SeriesReview> reviewsData = [];

  @override
  Future<SeriesDetails?> details() async => detailsData;

  /// What the server was asked to load again (#74).
  @override
  Future<void> refreshMetadata() async => server.calls.add('refresh series $id');

  /// Following (#31): the server's list of followed series is kept in [FakeServer.followed].
  @override
  Future<SeriesFollow> setFollow({bool? newVolumes, bool? releases}) async {
    final now = SeriesFollow(
      newVolumes: newVolumes ?? follow?.newVolumes ?? true,
      releases: releases ?? follow?.releases ?? true,
    );
    follow = now;
    server.followed[this] = now;
    return now;
  }

  @override
  Future<void> unfollow() async {
    follow = null;
    server.followed.remove(this);
  }

  @override
  Future<SeriesSuggestions?> suggestions() async => suggestionsData;

  @override
  Future<SeriesReviews?> reviews({int page = 1, int perPage = 10}) async => SeriesReviews(
    reviews: reviewsData.skip((page - 1) * perPage).take(perPage).toList(),
    page: page,
    perPage: perPage,
    total: reviewsData.length,
  );

  @override
  Future<void> setSourceIds(Map<String, int?> ids) async => server.call('sourceIds $id ${jsonEncode(ids)}');
}

class FakeBook extends KuebikoBook {
  FakeBook(this.server, int id, String name, Library library)
    : super(id, library, name, FakeCaches(server), server.client, path: '${library.path}/$name.epub');

  final FakeServer server;
  final Map<String, dynamic> details = {};
  int page = 0;

  /// As the lists of the server name it (#71).
  @override
  int? get listedSeriesId => details['series'] is FakeSeries ? int.parse((details['series'] as FakeSeries).id) : null;

  @override
  Future<Map> metadata() async => {'name': name, ...details};

  /// What fits this book (#48); none unless a test sets it.
  List<BookSuggestion> suggestionsData = [];

  @override
  Future<List<BookSuggestion>> suggestions() async => suggestionsData;

  @override
  Future<Progress> getProgress() async => Progress(currentPage: page, maxPage: 100);

  @override
  Future<void> setProgress(Progress progress) async {
    server.call('progress $id ${progress.currentPage}');
    page = progress.currentPage;
  }

  @override
  Future<Uint8List> cover({int? maxWidth, int? maxHeight}) async => throw FileNotFoundException();

  @override
  Future<KuebikoDownload> download([Formats? format]) async {
    server.call('download $id ${format?.name}');
    final bytes = File('test/assets/novel.epub').readAsBytesSync();
    // in pieces, as from the network
    final chunks = [for (var i = 0; i < bytes.length; i += 16 * 1024) bytes.sublist(i, min(i + 16 * 1024, bytes.length))];
    return KuebikoDownload(stream: Stream.fromIterable(chunks), length: bytes.length, filename: '$name.epub');
  }

  @override
  Future<Conversion> startConversion(Formats format) async {
    server.call('convert $id ${format.name}');
    return Conversion(convertId: 'c', status: JobStatus.completed, format: format.name, downloadUrl: Uri());
  }

  @override
  Future<void> update({
    String? name,
    String? author,
    int? series,
    num? numberOfVolume,
    String? publisher,
    String? language,
    List<String>? genre,
    List<String>? tag,
    String? description,
    String? ageRating,
    DateTime? releaseDate,
    BookType? type,
    String? isbn,
    List<String>? locked,
  }) async {
    server.call('update $id $name $locked${isbn == null ? '' : ' isbn $isbn'}');
    this.name = name ?? this.name;
    details.addAll({'author': author, 'number_of_volume': numberOfVolume, 'isbn': isbn, 'locked': locked});
  }

  @override
  Future<void> delete() async {
    server.call('delete $id');
    server.books.remove(this);
  }
}

class FakeUser extends KuebikoUser {
  FakeUser(this.server, int id, String name, String email, List<String> roles, {List<int>? libraries})
    : super(id, name, email, roles, server.client, FakeCaches(server), libraries: libraries);

  final FakeServer server;

  @override
  Future<List<Book>> readingBooks() async => server.books.where((b) => b.page > 0 && b.page < 100).toList();

  @override
  Future<List<Book>> finishedBooks() async => server.books.where((b) => b.page >= 100).toList();

  @override
  Future<List<Book>> unreadBooks() async => server.books.where((b) => b.page == 0).toList();

  @override
  Future<void> adminUpdate() async => server.call(
    'updateUser $name $roles${isAdmin ? '' : ' $libraryIds'}'
    '${isAdmin || (uploadLibraryIds ?? const []).isEmpty ? '' : ' upload $uploadLibraryIds'}',
  );

  @override
  Future<void> adminDelete() async {
    server.call('deleteUser $name');
    server.accounts.remove(this);
  }

  @override
  Future<void> update(String password) async => server.call('profile $name $email $password');

  @override
  Future<void> tokenDelete(int tokenId) async => server.call('logoutDevice $tokenId');
}

class FakeSettings extends Settings {
  FakeSettings(this.server) : super(server.client);

  final FakeServer server;
  List<Task> jobs = [
    Task(id: 'a', type: JobType.import, status: JobStatus.running, progress: 64, filename: 'new.epub', library: 1),
    Task(id: 'b', type: JobType.import, status: JobStatus.failed, filename: 'broken.epub', library: 1, error: 'no EPUB'),
    Task(id: 'c', type: JobType.convert, status: JobStatus.completed, format: 'pdf', book: 2, library: 1),
  ];
  List<Review> open = [
    Review(
      reason: 'metadata',
      task: Task(
        id: 'r',
        type: JobType.import,
        status: JobStatus.needsReview,
        filename: 'nordlicht_final.epub',
        library: 1,
        result: {
          'candidates': [
            {'title': 'Nordlicht 3', 'author': 'Jonna Falk', 'source': 'anilist', 'score': .78},
            {'series': 'Nordlichter', 'author': 'Pia Sander', 'source': 'google_books', 'score': .61},
          ],
        },
      ),
    ),
  ];

  @override
  Future<List<Task>> tasks({TaskState state = TaskState.active, JobType? type, int? limit}) async => jobs;

  @override
  Future<Task> retryTask(String id) async {
    server.call('retry $id');
    return jobs.first;
  }

  @override
  Future<List<Review>> reviews({JobType? type}) async => open;

  @override
  Future<Task> decideReview(
    String id,
    ReviewAction action, {
    PdfMode? pdfMode,
    int? candidate,
    String? comment,
    BookHints? meta,
  }) async {
    server.call('decide $id ${action.name} $candidate');
    open = [];
    return jobs.first;
  }

  @override
  Future<ServerSettings> getServerSettings() async => ServerSettings(
    url: Uri.parse('https://books.example.org'),
    scanInterval: 900,
    providerOrder: MetadataProvider.values,
    anisearchToken: '********',
    anisearchTokenInvalid: true,
    anilistRedirectUriEffective: 'https://books.example.org/auth/anilist/callback',
    matchThreshold: .85,
    metadataReview: true,
    keepOriginal: true,
    conversionTtl: 604800,
  );

  @override
  Future<Map<String, dynamic>> get() async => {
    'mysql': {'host': 'mysql', 'port': 3306, 'source': 'environment'},
    'redis': {'host': 'redis', 'port': 6379, 'database': 0, 'source': 'api'},
  };

  @override
  Future<ServerSettings> update({
    Uri? url,
    SmtpConfig? smtpConfig,
    int? scanInterval,
    String? anilistToken,
    String? googleBooksKey,
    String? anilistClientId,
    String? anilistClientSecret,
    String? anilistRedirectUri,
    String? anisearchClientId,
    String? anisearchClientSecret,
    String? anisearchRedirectUri,
    String? mangabakaClientId,
    String? mangabakaClientSecret,
    String? mangabakaRedirectUri,
    String? anisearchToken,
    List<MetadataProvider>? providerOrder,
    List<SeriesSource>? seriesSources,
    double? matchThreshold,
    bool? metadataReview,
    bool? keepOriginal,
    int? conversionTtl,
    MysqlConfig? mysqlConfig,
    RedisConfig? redisConfig,
  }) async {
    final sent = {
      'scan': ?scanInterval,
      'redis': ?redisConfig?.host,
      'mysql': ?mysqlConfig?.host,
      'sources': ?seriesSources?.map((source) => source.value).toList(),
      // only a changed token: the mask and an empty field are what the form sends unchanged
      'anisearch': ?(anisearchToken == null || anisearchToken.isEmpty || anisearchToken == '********' ? null : anisearchToken),
    };
    server.call('settings ${jsonEncode(sent)}');
    return getServerSettings();
  }
}

/// Fresh services without any data of another test.
Future<void> resetServices([Map<String, String> stored = const {}]) async {
  FlutterSecureStorage.setMockInitialValues({...stored});
  await setupSettings();
  initServices();
  ClientService.service = ClientService();
  await ClientService.service.ready;
  StorageService.service = StorageService(files: MemoryFileStore());
}

/// The app with [server] as its only client, or without any.
Future<AppState> openApp(
  WidgetTester tester,
  String path, {
  FakeServer? server,
  bool web = false,
  bool onlyOwnInstance = false,
  Size size = const Size(1440, 900),
  Locale locale = const Locale('de'),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SizedBox());
  await resetServices();
  final state = AppState(web: web, onlyOwnInstance: onlyOwnInstance, origin: Uri.parse('https://books.example.org/'));
  if (server == null) {
    state.phase = AppPhase.signedOut;
  } else {
    ClientService.service.clients['home'] = server;
    await state.select('home');
  }
  await tester.pumpWidget(appFor(state, path, locale: locale));
  await settle(tester);
  return state;
}

/// The app for [state]; like `main`, the pages find [state] through GetIt.
Widget appFor(AppState state, String path, {Locale locale = const Locale('de')}) {
  registerState(state);
  return KuebikoApp(key: UniqueKey(), state: state, initialLocation: path, locale: locale);
}

/// Makes [state] the one the pages get from GetIt, in place of the one of an earlier test.
void registerState(AppState state) {
  final getIt = GetIt.instance;
  if (getIt.isRegistered<AppState>()) {
    if (identical(getIt<AppState>(), state)) return;
    getIt.unregister<AppState>();
  }
  getIt.registerSingleton<AppState>(state);
}

/// Like `pumpAndSettle`, but also for pages that ask the server again every few seconds.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

class FakeFollows extends Follows {
  FakeFollows(this.server) : super(server.client);

  final FakeServer server;

  @override
  Future<List<FollowedSeries>> list() async => [
    for (final MapEntry(key: series, value: follow) in server.followed.entries.toList().reversed)
      FollowedSeries(seriesId: int.parse(series.id), name: series.name, libraryId: series.library.id, follow: follow),
  ];

  @override
  Future<bool> followOnRead() async => server.followOnRead;

  @override
  Future<void> setFollowOnRead(bool on) async => server.followOnRead = on;
}

class FakeAccountLinks extends AccountLinks {
  FakeAccountLinks(this.server) : super(server.client);

  final FakeServer server;

  AnilistLink get _link =>
      AnilistLink(
        configured: true,
        connected: server.anilistAccount != null,
        name: server.anilistAccount,
        sync: server.anilistSync,
        pending: 1,
      );

  @override
  Future<AnilistLink> anilist() async => _link;

  @override
  Future<Uri> connectAnilist() async {
    server.accountCalls.add('connect');
    return Uri.parse('https://anilist.co/api/v2/oauth/authorize?client_id=1&state=x');
  }

  AnisearchLink get _anisearchLink =>
      AnisearchLink(
        configured: true,
        connected: server.anisearchAccount != null,
        name: server.anisearchAccount,
        syncTo: server.anisearchTo,
        syncFrom: server.anisearchFrom,
        lastSyncResult: '2 volumes of 1 series marked as read',
        pending: 1,
      );

  @override
  Future<AnisearchLink> anisearch() async => _anisearchLink;

  @override
  Future<AnisearchLink> setAnisearchSync({bool? to, bool? from}) async {
    server.accountCalls.add('anisearch to=$to from=$from');
    server.anisearchTo = to ?? server.anisearchTo;
    server.anisearchFrom = from ?? server.anisearchFrom;
    return _anisearchLink;
  }

  @override
  Future<AnisearchLink> disconnectAnisearch() async {
    server.accountCalls.add('disconnect anisearch');
    server.anisearchAccount = null;
    return _anisearchLink;
  }

  @override
  Future<AnilistLink> setAnilistSync(bool on) async {
    server.accountCalls.add('sync $on');
    server.anilistSync = on;
    return _link;
  }

  MangabakaLink get _mangabakaLink => MangabakaLink(
        configured: true,
        connected: server.mangabakaAccount != null,
        name: server.mangabakaAccount,
        personalToken: server.mangabakaPersonalToken,
        syncTo: server.mangabakaTo,
        syncFrom: server.mangabakaFrom,
        lastSyncResult: '2 volumes of 1 series marked as read',
        pending: 1,
      );

  @override
  Future<MangabakaLink> mangabaka() async => _mangabakaLink;

  @override
  Future<MangabakaLink> setMangabakaSync({bool? to, bool? from}) async {
    server.accountCalls.add('mangabaka to=$to from=$from');
    server.mangabakaTo = to ?? server.mangabakaTo;
    server.mangabakaFrom = from ?? server.mangabakaFrom;
    return _mangabakaLink;
  }

  @override
  Future<MangabakaLink> disconnectMangabaka() async {
    server.accountCalls.add('disconnect mangabaka');
    server.mangabakaAccount = null;
    return _mangabakaLink;
  }

  @override
  Future<AnilistLink> disconnectAnilist() async {
    server.accountCalls.add('disconnect');
    server.anilistAccount = null;
    return _link;
  }
}

class FakeNotifications extends Notifications {
  FakeNotifications(this.server) : super(server.client);

  final FakeServer server;

  int get _unread => server.notificationList.where((n) => !n.read).length;

  @override
  Future<NotificationList> list() async =>
      NotificationList(notifications: List.of(server.notificationList), unread: _unread);

  @override
  Future<int> unread() async => _unread;

  @override
  Future<int> markRead(int id) async {
    final list = server.notificationList;
    final index = list.indexWhere((n) => n.id == id);
    if (index >= 0) list[index] = list[index].asRead();
    return _unread;
  }

  @override
  Future<void> markAllRead() async {
    final list = server.notificationList;
    for (var i = 0; i < list.length; i++) {
      list[i] = list[i].asRead();
    }
  }

  @override
  Future<int> delete(int id) async {
    server.notificationList.removeWhere((n) => n.id == id);
    return _unread;
  }

  @override
  Future<void> deleteAll() async => server.notificationList.clear();

  @override
  Future<NotificationPreferences> preferences() async =>
      NotificationPreferences(
        email: server.emailNotifications,
        mailAvailable: server.mailAvailable,
        announcements: server.announcements,
      );

  @override
  Future<void> setAnnouncements(bool on) async => server.announcements = on;

  @override
  Future<void> setEmail(bool on) async => server.emailNotifications = on;
}

class FakeReleases extends Releases {
  FakeReleases(this.server) : super(server.client);

  final FakeServer server;

  @override
  Future<List<Release>> list() async => List.of(server.releaseList);

  @override
  Future<List<Release>> ofSeries(int seriesId) async => server.releaseList.where((r) => r.seriesId == seriesId).toList();

  @override
  Future<List<MissingVolume>> missing(int seriesId) async => server.missingVolumes[seriesId] ?? const [];
}

class FakeTwoFactor extends TwoFactor {
  FakeTwoFactor(this.server) : super(server.client);

  final FakeServer server;

  @override
  Future<TwoFactorStatus> status() async =>
      TwoFactorStatus(totp: server.totp, recoveryCodesLeft: server.totp ? 10 : 0, passkeys: server.passkeyList.length);

  @override
  Future<TotpSetup> setup(String password) async {
    if (password != 'password') throw InvalidKeyException();
    return const TotpSetup(secret: 'GEZDGNBVGY3TQOJQ', uri: 'otpauth://totp/Kuebiko:holo?secret=GEZDGNBVGY3TQOJQ');
  }

  @override
  Future<List<String>> confirm(String code) async {
    if (code != '123456') throw ValidationException('code: wrong code');
    server.totp = true;
    return const ['aaaa-bbbb', 'cccc-dddd'];
  }

  @override
  Future<List<String>> regenerate(String password) async => const ['eeee-ffff'];

  @override
  Future<void> disable(String password) async => server.totp = false;

  @override
  Future<void> reset(int userId) async => server.twoFactorCalls.add('reset $userId');
}

/// Logs in like a server with a second factor (#20): code 123456.
class TwoFactorLogin extends ClientService {
  TwoFactorLogin(this.server);

  final FakeServer server;
  final List<String?> codes = [];

  /// Signed in with a passkey (#21): the account, if one was named.
  final List<String?> passkeyLogins = [];

  @override
  Future<bool> addKuebikoPasskeyClient(Uri hostAddress, String deviceName, String? email, String localName,
      {String? userAgent}) async {
    passkeyLogins.add(email);
    return addClient(server, localName);
  }

  @override
  Future<bool> addKuebikoClient(Uri hostAddress, String deviceName, String username, String password, String localName,
      {String? userAgent, String? twoFactorCode}) async {
    codes.add(twoFactorCode);
    if (twoFactorCode == null) throw const TwoFactorException('required');
    if (twoFactorCode != '123456') throw const TwoFactorException('wrong');
    return addClient(server, localName);
  }
}

class FakePasskeys extends Passkeys {
  FakePasskeys(this.server) : super(server.client);

  final FakeServer server;

  @override
  Future<List<Passkey>> list() async => List.of(server.passkeyList);

  @override
  Future<PasskeyOptions> registerOptions(String password) async {
    if (password != 'password') throw InvalidKeyException();
    return const PasskeyOptions(challengeId: 'c1', publicKey: {'challenge': 'abc'});
  }

  @override
  Future<List<String>> register(PasskeyOptions options, String name, Map credential) async {
    server.registeredCredentials.add(credential);
    final first = server.passkeyList.isEmpty && !server.totp;
    server.passkeyList.add(Passkey(id: server.passkeyList.length + 1, name: name.isEmpty ? 'Passkey' : name));
    return first ? const ['aaaa-bbbb'] : const [];
  }

  @override
  Future<void> delete(int id) async => server.passkeyList.removeWhere((p) => p.id == id);
}

/// A browser with a security key (#21).
class FakePasskeyBrowser extends PasskeyBrowser {
  final List<Map> asked = [];

  @override
  bool get supported => true;

  @override
  Future<Map> create(Map publicKey) async {
    asked.add(publicKey);
    return {'id': 'a2V5', 'type': 'public-key', 'response': {'clientDataJSON': 'e30', 'attestationObject': 'oA'}};
  }

  @override
  Future<Map> get(Map publicKey) async {
    asked.add(publicKey);
    return {'id': 'a2V5', 'type': 'public-key', 'response': {'clientDataJSON': 'e30'}};
  }
}
