import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:event/event.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;
import 'package:version/version.dart';

import '../cache/storage.dart';
import '../services/storage/limited.dart';
import '../services/client/client_feature.dart';
import '../services/client/client_service.dart';
import '../services/ebook/parted_book.dart';
import '../services/reader/reading_progress.dart';
import '../services/storage/storage.dart';
import '../vendors/local/model/client.dart';
import 'browser.dart';
import 'models/book.dart';
import 'models/series.dart';
import 'models/library.dart';
import 'models/uploaded_volumes.dart';
import 'models/job_info.dart';
import 'models/book_sort.dart';
import 'models/book_field.dart';
import 'models/connection.dart';
import 'models/mail_settings.dart';
import 'app_phase.dart';
import 'conversion_failed.dart';

part 'app_state_details.dart';
part 'app_state_pins.dart';
part 'app_state_books.dart';
part 'app_state_series.dart';
part 'app_state_notifications.dart';
part 'app_state_libraries.dart';
part 'app_state_admin.dart';

/// Everything the pages read, for the client that is chosen at the moment.
class AppState {
  AppState({
    this.web = kIsWeb,
    Uri? origin,
    this.onlyOwnInstance = const bool.fromEnvironment('ownInstanceOnly', defaultValue: false),
  }) : origin = origin ?? Uri.base;

  static const String _selectedKey = 'design.selectedClient';
  static const String _themeKey = 'design.theme';

  /// The web app belongs to the server it comes from. The apps know several servers and providers.
  final bool web;
  /// Only the server the app comes from, without a choice of others: `--dart-define=ownInstanceOnly=true`, in tests
  /// given directly.
  final bool onlyOwnInstance;
  final Uri origin;
  // gives the removed client
  final Event<Value<api.Client>> clientRemovedEvent = Event();
  // gives the new client
  final Event<Value<api.Client>> clientAddedEvent = Event();
  // Gives the old and new client
  final Event<Values<api.Client, api.Client>> clientChangedEvent = Event();
  // is triggered when a new user is created and is broadcasting the new user
  final Event<Value<api.User>> userCreatedEvent = Event();
  final Event<Value<api.User>> userDeletedEvent = Event();
  final Event<Value<api.User>> userUpdatedEvent = Event();
  // the user signed in with the chosen client: loaded or changed in the profile
  final Event<Value<api.User>> currentUserChangedEvent = Event();
  final Event<Value<Book>> bookRemovedFromDeviceEvent = Event();
  final Event<Value<Book>> bookStoredOnDeviceEvent = Event();
  final Event<Values<Book, int>> positionSavedEvent = Event();
  // sent once the conversion is done: the book and the finished conversion
  final Event<Values<Book, api.Conversion>> conversionFinishedEvent = Event();
  final Event<Value<Book>> bookMetadataSavedEvent = Event();
  final Event<Value<Book>> bookDeletedEvent = Event();
  final Event<Value<Book>> bookDataFetchedEvent = Event();
  // details of several books arrived, at most once per 40 ms: for pages, the cards take bookDataFetchedEvent
  final Event detailsLoadedEvent = Event();
  final Event<Value<Library>> libraryUpdatedEvent = Event();
  final Event<Value<List<JobInfo>>> uploadsAddedToQueueEvent = Event();
  final Event<Value<JobInfo>> fileUploadCompletedOrErrorEvent = Event();
  final Event<Value<JobInfo>> fileUploadProgressUpdate = Event();
  final Event<Value<JobInfo>> jobRemovedEvent = Event();
  // tasks and reviews of the server are there again
  final Event tasksLoadedEvent = Event();
  // the notifications and how many of them are unread
  final Event<Values<List<api.KuebikoNotification>, int>> notificationsLoadedEvent = Event();
  final Event notificationsAllDeletedEvent = Event();
  final Event<Value<api.KuebikoNotification>> notificationDeletedEvent = Event();
  final Event notificationsAllMarkedAsReadEvent = Event();
  final Event<Value<api.KuebikoNotification>> notificationMarkAsReadEvent = Event();
  final Event pinsChangedEvent = Event();
  final Event<Value<Series>> seriesDeletedEvent = Event();
  final Event<Value<Series>> seriesUnfollowedEvent = Event();
  final Event<Value<Series>> seriesFollowedEvent = Event();
  final Event<Value<Series>> seriesSavedEvent = Event();
  final Event<Value<Series>> seriesDetailsLoadedEvent = Event();
  final Event<Value<AppPhase>> appPhaseChangedEvent = Event();
  final Event<Value<ThemeMode>> themeModeChangedEvent = Event();
  final Event listsUnloadedEvent = Event();
  // libraries, books and pins are there; series and reading lists still follow with listsLoadedEvent
  final Event booksLoadedEvent = Event();
  final Event listsLoadedEvent = Event();
  // loading the lists failed; the error is also in `error`
  final Event<Value<Object>> listsFailedEvent = Event();

  final ReadingProgressService progress = ReadingProgressService();

  ClientService get _clients => ClientService.service;
  StorageService get _storage => StorageService.service;

  AppPhase phase = AppPhase.starting;
  ThemeMode themeMode = ThemeMode.system;

  /// `connections` of the server before the setup: `environment` ones are not asked for.
  Map<String, String?> setupConnections = const {};

  // ---------------------------------------------------------------- start, login, choice of client

  Future<void> start() async {
    switch(await storage.read(key: _themeKey)) {
      case 'dark':
        themeMode = ThemeMode.dark;
      case 'light':
        themeMode = ThemeMode.light;
      case 'system':
      default:
        themeMode = ThemeMode.system;
    }
    await _clients.ready;
    if (web && !await _serverIsReady()) {
      _enter(AppPhase.setup);
      return;
    }
    final names = _clients.clients.keys;
    final stored = await storage.read(key: _selectedKey);
    if (names.contains(stored)) {
      await select(stored!);
    } else if (web && names.isNotEmpty) {
      await select(names.first);
    } else {
      _enter(AppPhase.signedOut);
    }
  }

  /// For the questions before the login, only in the web app.
  api.KuebikoConfig _config() => api.KuebikoConfig(
    appName: 'Official Kuebiko App',
    appVersion: Version(1, 0, 0),
    baseUrl: Uri.parse(origin.origin),
    deviceName: '',
    userAgent: browserUserAgent(),
  );

  Future<bool> _serverIsReady() async {
    try {
      final status = await api.KuebikoClient(_config()).serverStatus();
      setupConnections = status.connections;
      return status.setup ?? status.state == 'Running';
    } catch (_) {
      return true; // the pages tell that the server does not answer
    }
  }

  void _enter(AppPhase next) {
    phase = next;
    appPhaseChangedEvent.broadcast(Value(next));
  }

  Map<String, api.Client> get clients => _clients.clients;
  String? get clientName => _clients.getCurrentLocalName();
  api.Client? get client => _clients.selectedClient;

  Future<void> select(String name) async {
    _clients.selectedClient = _clients.clients[name];
    _clients.selectedLibrary = null;
    await storage.write(key: _selectedKey, value: name);
    _reset();
    _enter(AppPhase.ready);
    await load();
  }

  /// After a client was added by one of the login pages.
  Future<void> added(String name) => select(name);

  Future<void> login({
    required Uri server,
    required String email,
    required String password,
    required String name,
    required String device,
    String? twoFactorCode,
  }) async {
    await _clients.addKuebikoClient(
      server,
      device,
      email,
      password,
      name,
      userAgent: web ? browserUserAgent() : null,
      twoFactorCode: twoFactorCode,
    );
    await added(name);
  }

  /// Signs in with a passkey (#21), without password.
  Future<void> loginWithPasskey({required Uri server, String? email, required String name, required String device}) async {
    await _clients.addKuebikoPasskeyClient(server, device, email, name, userAgent: web ? browserUserAgent() : null);
    await added(name);
  }

  /// Forgets a client. A Kuebiko server also forgets this device.
  Future<void> remove(String name) async {
    final removed = _clients.clients[name];
    // a server forgets this device, J-Novel Club the session and the stored login
    if (removed != null && removed is! LocalClient) {
      try {
        await removed.delete();
      } catch (_) {
        // not reachable, or already logged out from another device
      }
    }
    if (removed is LocalClient) {
      // the books are only here; their keys contain the name of the open client
      final open = client;
      _clients.selectedClient = removed;
      await removed.delete();
      _clients.selectedClient = open;
    }
    final current = removed == client;
    await _clients.removeClient(name);
    if (removed != null) clientRemovedEvent.broadcast(Value(removed));
    if (current) {
      _clients.selectedClient = null;
      await storage.delete(key: _selectedKey);
      _reset();
      _enter(AppPhase.signedOut);
    }
  }

  Future<void> setup({
    required String token,
    required String name,
    required String email,
    required String password,
    required Uri url,
    required int scanInterval,
    required Connection mysql,
    required Connection redis,
    String anilistToken = '',
    String anisearchToken = '',
    MailSettings? mail,
  }) async {
    await api.setup(
      config: _config(),
      setupToken: token,
      url: url,
      scanInterval: scanInterval,
      adminUsername: name,
      adminEmail: email,
      adminPassword: password,
      mysqlConfig: mysql.toMysql(),
      redisConfig: redis.toRedis(),
      anilistToken: anilistToken.isEmpty ? null : anilistToken,
      smtpConfig: mail?.toConfig(),
      settings: anisearchToken.isEmpty ? null : api.ServerSettings(anisearchToken: anisearchToken),
    );
    _enter(AppPhase.signedOut);
  }

  Future<void> forgotPassword(Uri? server, String email) => api.KuebikoClient.forgetPassword(
    server == null
        ? _config()
        : api.KuebikoConfig(
            appName: 'Official Kuebiko App',
            appVersion: Version(1, 0, 0),
            baseUrl: server,
            deviceName: '',
          ),
    email,
  );

  // --------------------------------------------------------------------- what this client can do

  bool _has(ClientFeature feature) => client != null && _clients.clientHasFeature(feature);

  api.KuebikoClient? get server => client is api.KuebikoClient ? client as api.KuebikoClient : null;

  bool get isAdmin => server != null && (user?.isAdmin ?? false);
  bool get hasLibraries => _has(ClientFeature.libraries);
  bool get canUpload => _has(ClientFeature.uploadEbooks);
  bool get canConvert => server != null;
  bool get canCreateLibraries => isAdmin || client is LocalClient;

  /// Local libraries have no series.
  bool get hasSeries => _has(ClientFeature.series) && client is! LocalClient;

  // ------------------------------------------------------------------------------------- the lists

  api.User? user;
  bool isLoading = false;
  Object? error;

  List<Library> libraries = [];
  final Map<int, Book> _books = {};
  final Map<int, Series> _series = {};
  List<int> _reading = [];
  List<int> _unread = [];
  List<int> _finished = [];
  List<int> _pinned = [];
  final List<JobInfo> uploads = [];
  List<api.Task> tasks = [];
  List<api.Review> reviews = [];
  int _generation = 0;

  Iterable<Book> get books => _books.values;
  Library? library(int id) => libraries.where((l) => l.id == id).firstOrNull;
  Series? series(int? id) => _series[id];

  final Map<int, Future<List<api.LibraryAuthor>>> _authors = {};
  final Map<int, Future<api.LibraryTerms>> _terms = {};
  final Map<String, Future<List<api.AuthorWork>>> _works = {};

  /// What an author made besides the series on the server (#67); asked for once per loading of the lists.
  Future<List<api.AuthorWork>> authorWorksOf(Library library, String key) {
    final source = library.source;
    if (source == null || key.isEmpty) return Future.value(const []);
    return _works['${library.id}/$key'] ??= source.authorWorks(key).catchError((Object error) {
      _works.remove('${library.id}/$key');
      throw error;
    });
  }

  /// Genres and tags of [library] (#55); asked for once per loading of the lists.
  Future<api.LibraryTerms> termsOf(Library library) {
    final source = library.source;
    if (source == null) return Future.value(api.LibraryTerms.empty);
    return _terms[library.id] ??= source.terms().catchError((Object error) {
      _terms.remove(library.id);
      throw error;
    });
  }

  /// Only servers group their books by author (#54).
  bool hasAuthors(Library library) => server != null && library.source is api.KuebikoLibrary;

  /// Who wrote what in [library] (#54); asked for once per loading of the lists.
  Future<List<api.LibraryAuthor>> authorsOf(Library library) {
    final source = library.source;
    if (source == null) return Future.value(const []);
    return _authors[library.id] ??= source.authors().catchError((Object error) {
      _authors.remove(library.id);
      throw error;
    });
  }
  Book? book(int id) => _books[id];
  List<Book> inLibrary(int id) => books.where((b) => b.libraryId == id).toList();
  List<Series> seriesOf(int library) =>
      _series.values.where((s) => s.libraryId == library).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  List<Library> get pinned => [for (final id in _pinned) ?library(id)];
  bool isPinned(Library library) => _pinned.contains(library.id);

  List<Book> _list(Iterable<int> ids, int? library) => [
    for (final id in ids)
      if (_books[id] case final book? when library == null || book.libraryId == library) book,
  ];

  List<Book> _ranked(BookSort sort, int? library) => sorted(
    (library == null ? books : inLibrary(library)).where((b) => b.ranks.containsKey(sort)),
    sort,
    descending: true,
  ).take(20).toList();

  List<Book> continueReading([int? library]) => _list(_reading, library);
  List<Book> finished([int? library]) => _list(_finished, library);
  /// Unread titles to start (#71): a series once, as its card, however many of its volumes are unread; a book
  /// without a series as itself. On the start page a series that is in several libraries comes once; in a library
  /// only its own. At most 20 entries, [Series] or [Book].
  List<Object> suggestions([int? library]) {
    final entries = <Object>[];
    final seen = <Object>{};
    for (final book in _list(_unread, library)) {
      final series = _series[book.seriesId];
      final Object entry = series ?? book;
      // the same series in two libraries has the same name
      final Object key = series == null ? book.id : (library == null ? series.name.trim().toLowerCase() : series.id);
      if (seen.add(key)) entries.add(entry);
      if (entries.length == 20) break;
    }
    return entries;
  }
  List<Book> recentlyAdded([int? library]) => _ranked(BookSort.upload, library);

  /// What was uploaded lately: several volumes of one series come as one [UploadedVolumes] at the place of
  /// the newest of them, the others as their [Book]. At most 20 entries.
  List<Object> recentUploads([int? library]) {
    final lately = sorted(
      (library == null ? books : inLibrary(library)).where((b) => b.ranks.containsKey(BookSort.upload)),
      BookSort.upload,
      descending: true,
    ).take(60).toList();
    // the series of a book is only known once its details are loaded
    for (final book in lately.where((b) => !b.hasDetails)) {
      loadDetails(book).catchError((_) {});
    }
    final groups = <int, List<Book>>{};
    for (final book in lately) {
      final series = _series[book.seriesId];
      if (series != null) (groups[series.id] ??= []).add(book);
    }
    final entries = <Object>[];
    final shown = <int>{};
    for (final book in lately) {
      final series = _series[book.seriesId];
      final volumes = series == null ? null : groups[series.id]!;
      if (series == null || volumes!.length < 2) {
        entries.add(book);
      } else if (shown.add(series.id)) {
        entries.add(UploadedVolumes(series, volumes));
      }
      if (entries.length == 20) break;
    }
    return entries;
  }
  List<Book> recentlyReleased([int? library]) => _ranked(BookSort.published, library);

  /// The first unread volume after a finished one.
  List<Book> nextVolumes([int? library]) => [
    for (final s in _series.values)
      if (library == null || s.libraryId == library)
        if (s.books case final volumes? when volumes.any((b) => b.isFinished) && !volumes.any((b) => b.isReading))
          ...volumes.where((b) => !b.isFinished).take(1),
  ];

  /// Dates come as places in a list of the server, the newest first.
  static List<Book> sorted(Iterable<Book> books, BookSort sort, {bool descending = false}) {
    const last = 1 << 30;
    int byName(Book a, Book b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());
    int compare(Book a, Book b) {
      final order = switch (sort) {
        BookSort.name => byName(a, b),
        BookSort.number => (a.number ?? a.ranks[sort] ?? last).compareTo(b.number ?? b.ranks[sort] ?? last),
        BookSort.upload || BookSort.published => (b.ranks[sort] ?? last).compareTo(a.ranks[sort] ?? last),
        _ => (a.ranks[sort] ?? last).compareTo(b.ranks[sort] ?? last),
      };
      return order != 0 ? (descending ? -order : order) : byName(a, b);
    }

    return books.toList()..sort(compare);
  }

  List<Book> search(String text) {
    final needle = text.trim().toLowerCase();
    if (needle.isEmpty) return [];
    return books
        .where((b) => b.name.toLowerCase().contains(needle) || b.author.toLowerCase().contains(needle))
        .toList();
  }

  void _reset() {
    _generation++;
    user = null;
    error = null;
    libraries = [];
    _books.clear();
    _series.clear();
    _authors.clear();
    _terms.clear();
    _works.clear();
    _reading = _unread = _finished = [];
    _pinned = [];
    uploads.clear();
    tasks = [];
    reviews = [];
    _waiting.clear();
  }

  Book _register(api.Book source, Library library) {
    // local libraries count their books themselves
    final id = client is LocalClient ? library.id * 1000000 + source.id : source.id;
    // the lists of the server name the series (#71)
    final listed = source is api.KuebikoBook ? source.listedSeriesId : null;
    final known = _books[id];
    if (known != null) return known..seriesId ??= listed;
    final book = Book(id: id, libraryId: library.id, source: source)..seriesId = listed;
    final extension = source.path?.split('.').last.toLowerCase();
    final format = bookFormats.where((f) => f.name == extension).firstOrNull;
    if (format != null) book.formats.add(format);
    return _books[id] = book;
  }

  Library _libraryOf(api.Book source) => source is api.KuebikoBook
      ? libraries.firstWhere((l) => l.id == source.library.id, orElse: () => libraries.first)
      : libraries.first;

  /// Loads the lists of the chosen client again.
  Future<void> load() async {
    final client = this.client;
    if (client == null) return;
    final generation = ++_generation;
    bool outdated() => generation != _generation;
    _authors.clear();
    _terms.clear();
    _works.clear();
    isLoading = true;
    restoringReading = false;
    error = null;
    listsUnloadedEvent.broadcast();
    try {
      if (client is api.KuebikoClient) await client.cacheController.libraryCache.update();
      final user = await client.currentUser();
      final sources = hasLibraries ? await client.getLibraries() : const <api.Library>[];
      if (outdated()) return;
      this.user = user;
      currentUserChangedEvent.broadcast(Value(user));
      libraries = hasLibraries
          ? [
              for (final (index, source) in sources.indexed)
                Library(id: client is LocalClient ? index + 1 : source.id, name: source.name, source: source),
            ]
          : [Library(id: 0, name: clientName ?? '', source: null)];
      final keep = {..._books};
      _books.clear();
      await _loadBooks(client, outdated);
      if (outdated()) return;
      // what is known about a book stays valid, only its place in the lists is new
      for (final book in books) {
        if (keep[book.id] case final old?) _copyDetails(old, book);
      }
      await _loadPins();
      if (outdated()) return;
      booksLoadedEvent.broadcast();
      await _loadSeries(client, outdated);
      await _loadReading(user, outdated);
      if (outdated()) return;
      isLoading = false;
      // set before the pages see the lists, so that the start page waits instead of telling there are no books
      restoringReading = _remembersReading;
      listsLoadedEvent.broadcast();
      await progress.synchronize((id) => books.where((b) => b.source.id == id).firstOrNull?.source);
      unawaited(loadTasks().catchError((_) {}));
      unawaited(_findNextVolumes());
      unawaited(_loadLocalReading());
    } catch (error) {
      if (outdated()) return;
      isLoading = false;
      restoringReading = false;
      this.error = error;
      listsFailedEvent.broadcast(Value(error));
      if (error is api.InvalidKeyException || error is api.MissingKeyException) {
        // the key was removed on another device
        await remove(clientName!);
      }
    }
  }

  Future<void> _loadBooks(api.Client client, bool Function() outdated) async {
    if (client is LocalClient) {
      for (final library in libraries) {
        final found = await library.source!.books(api.BookSorting.name, api.SortingDirection.asc);
        if (outdated()) return;
        for (final source in found) {
          // the highest number is the newest
          _register(source, library)
            ..ranks[BookSort.upload] = -source.id
            ..formats.add(api.Formats.epub);
        }
      }
      return;
    }
    if (client is! api.KuebikoClient) return; // these load the books with their series
    const newestFirst = {BookSort.upload, BookSort.published};
    final lists = await Future.wait([
      for (final sort in BookSort.values)
        client.getBooks(
          sort.sorting,
          newestFirst.contains(sort) ? api.SortingDirection.desc : api.SortingDirection.asc,
        ),
    ]);
    if (outdated()) return;
    for (final (index, sort) in BookSort.values.indexed) {
      for (final (rank, source) in lists[index].indexed) {
        _register(source, _libraryOf(source)).ranks[sort] = rank;
      }
    }
  }

  Future<void> _loadSeries(api.Client client, bool Function() outdated) async {
    if (!hasSeries) return;
    var next = 1;
    final found = <Series>[];
    for (final library in libraries) {
      final sources = library.source == null ? await client.getAllSeries() : await library.source!.series();
      for (final source in sources) {
        final id = client is api.KuebikoClient ? int.parse(source.id) : next++;
        found.add(Series(id: id, libraryId: library.id, source: source)..books = _series[id]?.books);
      }
    }
    if (outdated()) return;
    _series
      ..clear()
      ..addEntries(found.map((s) => MapEntry(s.id, s)));
  }

  /// Providers without a server (Tiger Translations, J-Novel Club) neither list what was read nor the books without
  /// their series; this device remembers which books were read, the positions are stored anyway.
  bool get _remembersReading => client != null && client is! api.KuebikoClient && client is! LocalClient;

  String get _readingKey => 'design.reading.$clientName';

  /// The books read last, the newest first: the ids of the provider for the book and its series.
  Future<List<({int book, String series})>> _readBooks() async {
    final stored = await storage.read(key: _readingKey);
    if (stored == null) return [];
    return [
      for (final entry in (jsonDecode(stored) as List).whereType<Map>())
        if ((entry['book'], entry['series']) case (final int book, final String series)) (book: book, series: series),
    ];
  }

  /// Puts [book] first among the books read on this device; at most 100 are kept.
  Future<void> _rememberRead(Book book) async {
    final series = _series[book.seriesId];
    if (!_remembersReading || series == null) return;
    final read = await _readBooks();
    // the reader saves on every page
    if (read.firstOrNull?.book == book.source.id) return;
    read.removeWhere((entry) => entry.book == book.source.id);
    read.insert(0, (book: book.source.id, series: series.source.id));
    await storage.write(
      key: _readingKey,
      value: jsonEncode([for (final entry in read.take(100)) {'book': entry.book, 'series': entry.series}]),
    );
  }

  /// While the books read on this device come back after the lists; the start page waits for them.
  bool restoringReading = false;

  /// After the lists: the books read on this device with their series, sorted by their stored positions into what
  /// is read, finished or still unread. The series load side by side.
  Future<void> _loadLocalReading() async {
    if (!_remembersReading) return;
    final generation = _generation;
    bool outdated() => generation != _generation;
    final read = await _readBooks().catchError((_) => <({int book, String series})>[]);
    if (outdated()) return;
    if (read.isEmpty) {
      restoringReading = false;
      _changed();
      return;
    }
    final found = <int, Book>{};
    try {
      final wanted = <String, Set<int>>{};
      for (final entry in read) {
        (wanted[entry.series] ??= {}).add(entry.book);
      }
      await Future.wait([
        for (final MapEntry(key: seriesId, value: ids) in wanted.entries)
          () async {
            final series = _series.values.where((s) => s.source.id == seriesId).firstOrNull;
            if (series == null) return;
            try {
              final volumes = await loadBooksOf(series);
              await Future.wait([
                for (final book in volumes.where((b) => ids.contains(b.source.id)))
                  loadDetails(book).then((_) => found[book.source.id] = book),
              ]);
            } catch (_) {
              // the provider is not reachable; the other series may still come
            }
          }(),
      ]);
    } finally {
      if (!outdated()) restoringReading = false;
    }
    if (outdated()) return;
    final reading = <int>[], finished = <int>[], unread = <int>[];
    for (final entry in read) {
      if (found[entry.book] case final book?) {
        (book.isFinished ? finished : book.isReading ? reading : unread).add(book.id);
      }
    }
    // read in this session while they were loading
    _reading = {..._reading, ...reading}.toList();
    _finished = {..._finished, ...finished}.toList();
    _unread = {..._unread, ...unread}.toList();
    _changed();
  }

  Future<void> _loadReading(api.User user, bool Function() outdated) async {
    final lists = await Future.wait([user.readingBooks(), user.finishedBooks(), user.unreadBooks()]);
    if (outdated()) return;
    List<int> ids(List<api.Book> list) => [
      for (final source in list)
        ?books
            .where((b) => b.source.id == source.id && (client is! LocalClient || b.name == source.name))
            .firstOrNull
            ?.id,
    ];
    // the server lists the books in the order they were opened for the first time
    _reading = ids(lists[0]).reversed.toList();
    _finished = ids(lists[1]).reversed.toList();
    _unread = ids(lists[2]);
    for (final book in books) {
      book
        ..listedAsReading = _reading.contains(book.id)
        ..listedAsFinished = _finished.contains(book.id);
    }
  }

  /// Series are only looked up for the books finished last, each costs two requests.
  Future<void> _findNextVolumes() async {
    if (server == null) return;
    final generation = _generation;
    for (final book in _list(_finished, null).take(8)) {
      try {
        await loadDetails(book);
        if (generation != _generation) return;
        if (_series[book.seriesId] case final series?) await loadBooksOf(series);
      } catch (_) {
        // only a suggestion
      }
    }
    _changed();
  }

  final List<(Book, Completer<void>)> _waiting = [];
  final Map<int, Future<void>> _loadingDetails = {};
  int _running = 0;

  bool _scheduled = false;

  /// Many details arrive in a row; the pages are only built again once for them.
  void _changed() {
    if (_scheduled) return;
    _scheduled = true;
    Timer(const Duration(milliseconds: 40), () {
      _scheduled = false;
      detailsLoadedEvent.broadcast();
    });
  }


  String get _pinKey => 'design.pinned.$clientName';

  /// Time between two questions about a running job; tests shorten it.
  static Duration pollInterval = const Duration(seconds: 2);

  // --------------------------------------------------------------------------- books: administration

  /// Counts changes of follows, so that the list of followed series loads again.
  int followChanges = 0;

  /// What the user is told, the latest first; null until loaded, and without a Kuebiko server.
  List<api.KuebikoNotification>? notifications;

  /// How many of them are unread.
  int unreadNotifications = 0;

  static bool _sameIds(List<int> a, List<int>? b) => b != null && a.toSet().containsAll(b) && b.toSet().containsAll(a);

  bool isThisDevice(api.Device device) => server!.isCurrentDevice(device);

  Future<void> logoutDevice(api.Device device) async => (await client!.currentUser()).tokenDelete(device.id);

  Future<api.ServerSettings> serverSettings() => server!.getSettings().getServerSettings();

  Future<({Connection mysql, Connection redis})> connections() async {
    final settings = await server!.getSettings().get();
    Map map(String key) => settings[key] is Map ? settings[key] as Map : const {};
    return (mysql: Connection.fromJson(map('mysql')), redis: Connection.fromJson(map('redis')));
  }
}
