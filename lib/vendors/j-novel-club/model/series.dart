import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:kuebiko_client/kuebiko_client.dart';
import '../../unsupported.dart';
import 'package:kuebiko_web_client/vendors/j-novel-club/http_client.dart';
import 'package:kuebiko_web_client/vendors/j-novel-club/model/book.dart';

/// A series of the library of the account, with only the volumes owned.
class JNovelClubSeries with UnsupportedSeries implements Series {
  /// `serie` of an entry of the library.
  final Map<String, dynamic> _serie;
  final JNovelClubHttpClient _httpClient;

  /// The entries of the library with a volume of this series.
  final List<Map<String, dynamic>> _entries = [];

  JNovelClubSeries(this._serie, this._httpClient);

  void add(Map<String, dynamic> entry) => _entries.add(entry);

  @override
  Future<List<Book>> books(BookSorting sorting, SortingDirection direction) async {
    final books = [
      for (final entry in _entries)
        JNovelClubBook(
          this,
          Map<String, dynamic>.from(entry['volume']),
          [for (final download in (entry['downloads'] as List? ?? const [])) Map<String, dynamic>.from(download)],
          _httpClient,
        ),
    ]..sort((a, b) => (a.number ?? 0).compareTo(b.number ?? 0));
    return direction == SortingDirection.desc ? books.reversed.toList() : books;
  }

  @override
  bool get hasCover => _coverUrl != null;

  String? get _coverUrl {
    final String? url = (_serie['cover'] as Map?)?['coverUrl'];
    return url == null || url.isEmpty ? null : url;
  }

  @override
  Future<Uint8List?> cover({int? maxWidth, int? maxHeight}) async {
    final url = _coverUrl;
    if (url == null) return null;
    Response res = await _httpClient.get(Uri.parse(url), responseType: ResponseType.bytes);
    return Uint8List.fromList(res.data);
  }

  @override
  int? get ageRating => _serie['ageRating'];

  @override
  String get author => '';

  @override
  String get description => _serie['description'] ?? '';

  @override
  String get genre => [for (final tag in (_serie['tags'] as List? ?? const [])) '$tag'].join(',');

  @override
  String get language => 'en';

  @override
  String get name => _serie['title'] ?? '';

  /// The volumes owned; J-Novel Club's count of all is not in the library.
  @override
  int get numberOfVolumes => _entries.length;

  @override
  String get publisher => 'J-Novel Club';

  @override
  String get type => '${_serie['type'] ?? ''}'.toLowerCase();

  @override
  BookType? get bookType => switch (_serie['type']) {
    'NOVEL' => BookType.lightNovel,
    'MANGA' => BookType.manga,
    _ => null,
  };

  @override
  String get id => _serie['id'];

  @override
  Series lockAgeRating() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series lockAuthor() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series lockDescription() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series lockGenre() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series lockLanguage() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series lockName() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series lockNumberOfVolumes() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series lockPublisher() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series lockType() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series unlockAgeRating() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series unlockAuthor() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series unlockDescription() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series unlockGenre() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series unlockLanguage() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series unlockName() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series unlockNumberOfVolumes() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series unlockPublisher() {
    // no support
    throw UnimplementedError();
  }

  @override
  Series unlockType() {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<void> update() {
    // no support
    throw UnimplementedError();
  }

  @override
  set ageRating(int? ageRating) {
    // no support
    throw UnimplementedError();
  }

  @override
  set author(String? author) {
    // no support
    throw UnimplementedError();
  }

  @override
  set description(String description) {
    // no support
    throw UnimplementedError();
  }

  @override
  set genre(String genre) {
    // no support
    throw UnimplementedError();
  }

  @override
  set language(String language) {
    // no support
    throw UnimplementedError();
  }

  @override
  set name(String name) {
    // no support
    throw UnimplementedError();
  }

  @override
  set numberOfVolumes(int? numberOfVolumes) {
    // no support
    throw UnimplementedError();
  }

  @override
  set publisher(String publisher) {
    // no support
    throw UnimplementedError();
  }

  @override
  set type(String type) {
    // no support
    throw UnimplementedError();
  }
}