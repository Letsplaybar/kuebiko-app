import 'dart:typed_data';

import 'package:kuebiko_client/kuebiko_client.dart';

/// Defaults for what only a Kuebiko server can do. The other providers mix them in, so that new
/// methods of the client library do not have to be added to each of them.
mixin UnsupportedBook implements Book {
  @override
  String? get path => null;

  @override
  Future<List<BookSuggestion>> suggestions() async => const [];

  @override
  Future<String> convert(Formats format) => throw UnimplementedError();

  @override
  Future<String> convertStatus(String convertId) => throw UnimplementedError();

  @override
  Future<Conversion> startConversion(Formats format) => throw UnimplementedError();

  @override
  Future<Conversion> conversionStatus(String convertId) => throw UnimplementedError();

  @override
  Future<Task> renewMetadata() => throw UnimplementedError();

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
    List<String>? locked
  }) => throw UnimplementedError();
}

mixin UnsupportedLibrary implements Library {
  /// Books on the device fetch nothing from series sources.
  @override
  bool get fetchDetails => false;
  @override
  set fetchDetails(bool on) {}
  @override
  bool get adultContent => false;
  @override
  set adultContent(bool on) {}

  @override
  Future<List<LibraryAuthor>> authors() async => const [];

  @override
  Future<List<AuthorWork>> authorWorks(String key) async => const [];

  @override
  Future<LibraryTerms> terms() async => LibraryTerms.empty;

  /// Without a server nobody else decides: books on the device can always be added.
  @override
  bool get canUpload => true;

  @override
  Future<Task> scan() => throw UnimplementedError();

  @override
  Future<Task> renewMetadata() => throw UnimplementedError();

  @override
  Future<void> update() => throw UnimplementedError();
}

mixin UnsupportedSeries implements Series {
  @override
  bool get hasCover => false;

  @override
  SeriesFollow? get follow => null;

  @override
  Future<SeriesFollow> setFollow({bool? newVolumes, bool? releases}) => throw UnsupportedError('follow');

  @override
  Future<void> unfollow() async {}

  @override
  Future<Uint8List?> cover({int? maxWidth, int? maxHeight}) async => null;

  @override
  Future<SeriesDetails?> details() async => null;

  @override
  Future<SeriesSuggestions?> suggestions() async => null;

  @override
  Future<SeriesReviews?> reviews({int page = 1, int perPage = 10}) async => null;

  @override
  Future<void> setSourceIds(Map<String, int?> ids) async => throw UnsupportedError('no sources here');

  @override
  List<String> get genres => genre.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  @override
  String? get ageRatingText => ageRating?.toString();

  @override
  BookType? get bookType => null;

  @override
  List<String> get locked => const [];

  @override
  set locked(List<String> fields) => throw UnimplementedError();

  @override
  set genres(List<String> genres) => throw UnimplementedError();

  @override
  set ageRatingText(String? ageRating) => throw UnimplementedError();

  @override
  set bookType(BookType? type) => throw UnimplementedError();

  @override
  Future<void> delete() => throw UnimplementedError();
}

mixin UnsupportedClient implements Client {
  @override
  Future<ServerStatus> serverStatus() => throw UnimplementedError();

  @override
  Future<DocumentationLinks> documentationLinks() => throw UnimplementedError();

  @override
  Future<Task> scanAll() => throw UnimplementedError();

  @override
  Future<Task> renewMetadataAll() => throw UnimplementedError();

  @override
  Future<Series> createSeries({
    required String name,
    String? author,
    String? description,
    int? numberOfVolumes,
    String? publisher,
    String? language,
    String? genre,
    int? ageRating,
    String? type,
    List<String> locked = const [],
    List<String>? genres,
    String? ageRatingText,
    BookType? bookType
  }) => throw UnimplementedError();

  @override
  Future<User> createUser(
      String email,
      String name,
      String password,
      List<String> role,
      [String? anilistName,
      String? anilistToken,
      List<int>? libraries,
      List<int>? uploadLibraries]
  ) => throw UnimplementedError();
}

mixin UnsupportedUser implements User {
  @override
  String? get anilistName => null;

  @override
  List<int>? get libraryIds => null;

  @override
  set libraryIds(List<int>? libraries) {}

  @override
  List<int>? get uploadLibraryIds => null;

  @override
  set uploadLibraryIds(List<int>? libraries) {}

  @override
  bool get isAdmin => false;

  @override
  Future<void> tokenDelete(int tokenId) => throw UnimplementedError();

  @override
  Future<void> adminDelete() => throw UnimplementedError();

  @override
  void setAnilist({String? name, String? token}) => throw UnimplementedError();
}
