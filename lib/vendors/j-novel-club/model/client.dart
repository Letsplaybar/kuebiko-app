import 'package:kuebiko_client/kuebiko_client.dart';
import '../../unsupported.dart';
import '../http_client.dart';
import 'cache_controller.dart';

import 'series.dart';
import 'user.dart';

class JNovelClubClient with UnsupportedClient implements Client {
  final JNovelClubHttpClient _httpClient;
  late final CacheController cacheController = JNovelClubCacheController(getAllSeries);
  String get token => _httpClient.token;
  JNovelClubUser? _user;

  JNovelClubClient(this._httpClient);

  @override
  Future<void> createFolder(String path) {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<Library> createLibrary(String name, String path, {bool fetchDetails = false, bool adultContent = false}) {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<User> currentUser() async {
    if (_user == null) {
      Map rawData = await _httpClient.getJson('/app/v2/me');
      // the profile of v2 is not documented: nothing of it may be missing
      _user = JNovelClubUser('${rawData['id'] ?? ''}', '${rawData['email'] ?? ''}', '${rawData['username'] ?? ''}', _httpClient);
    }
    return _user!;
  }

  /// Signs out at J-Novel Club and forgets the login stored for renewing the token.
  @override
  Future<void> delete() => _httpClient.logout();

  @override
  Future<Uri> docs() {
    // TODO: implement docs
    throw UnimplementedError();
  }

  /// Only what the account owns: the series of the volumes in its library, in the order of their names.
  @override
  Future<List<Series>> getAllSeries() async {
    final Map<String, JNovelClubSeries> series = {};
    for (final entry in await _library()) {
      final serie = entry['serie'];
      if (serie is! Map || entry['volume'] is! Map || entry['status'] != 'READY') continue;
      series.putIfAbsent(serie['id'], () => JNovelClubSeries(Map<String, dynamic>.from(serie), _httpClient)).add(entry);
    }
    return series.values.toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// The entries of the library, loaded again on every call; it comes in pages.
  Future<List<Map<String, dynamic>>> _library() async {
    final entries = <Map<String, dynamic>>[];
    var skip = 0;
    while (true) {
      final page = await _httpClient.getJson('/app/v2/me/library', {if (skip > 0) 'skip': skip});
      final books = [for (final book in (page['books'] as List? ?? const [])) Map<String, dynamic>.from(book)];
      entries.addAll(books);
      final pagination = page['pagination'];
      if (books.isEmpty || pagination is! Map || pagination['lastPage'] != false) return entries;
      skip += books.length;
    }
  }

  @override
  Future<List<Book>> getBooks(BookSorting sorting, SortingDirection sortingDirection) {
    // TODO: implement getBooks
    throw UnimplementedError();
  }

  @override
  KuebikoConfig getConfig() {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<List<String>> getFolderContent([String? path]) {
    // no support
    throw UnimplementedError();
  }

  @override
  bool getInitialized() => true;

  @override
  Future<List<Library>> getLibraries() {
    // no support
    throw UnimplementedError();
  }

  @override
  Settings getSettings() {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<List<User>> getUsers() {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<String> status() async => 'Running';

}