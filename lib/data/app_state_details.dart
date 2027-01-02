part of 'app_state.dart';

/// Details and covers of books, loaded a few at a time.
extension AppStateDetails on AppState {
  /// Books of a series in the order of the volumes.
  Future<List<Book>> loadBooksOf(Series series, {bool again = false}) async {
    if (series.books != null && !again) return series.books!;
    final sources = await series.source.books(
      client is api.KuebikoClient ? api.BookSorting.number : api.BookSorting.name,
      api.SortingDirection.asc,
    );
    final library = this.library(series.libraryId)!;
    final found = <Book>[];
    for (final (index, source) in sources.indexed) {
      final book = _register(source, library)..seriesId = series.id;
      if (server == null) book.ranks.putIfAbsent(BookSort.number, () => index);
      found.add(book);
    }
    series.books = found;
    seriesDetailsLoadedEvent.broadcast(Value(series));
    return found;
  }

  /// The parts are books themselves, with ids of their own.
  Future<List<Book>> partsOf(Book book) async {
    final source = book.source;
    if (source is! PartedBook) return const [];
    final library = this.library(book.libraryId)!;
    return [for (final part in await source.parts()) _register(part, library)..seriesId = book.seriesId];
  }

  // -------------------------------------------------------------------------- details and covers

  /// Metadata and progress of a book. A page full of covers asks for many at once; a few run at a time.
  Future<void> loadDetails(Book book, {bool again = false}) {
    if (book.hasDetails && !again) return Future.value();
    return _loadingDetails[book.id] ??= () {
      final completer = Completer<void>();
      _waiting.add((book, completer));
      _work();
      // without a block the callback would return, and wait for, this future itself
      return completer.future.whenComplete(() {
        _loadingDetails.remove(book.id);
      });
    }();
  }

  void _work() {
    while (_running < 6 && _waiting.isNotEmpty) {
      final (book, completer) = _waiting.removeAt(0);
      _running++;
      _fetchDetails(book).then(completer.complete, onError: completer.completeError).whenComplete(() {
        _running--;
        _work();
      });
    }
  }

  Future<void> _fetchDetails(Book book) async {
    final data = await book.source.metadata();
    api.Progress? read;
    try {
      read = progress.syncsWithServer ? await book.source.getProgress() : await progress.local(book.source);
    } catch (_) {
      // not reachable, or the provider has none for this book: what this device read
      read = await progress.local(book.source).catchError((_) => null);
    }
    List<String> list(dynamic value) => value is List
        ? value.map((e) => e.toString()).toList()
        : value == null || value == ''
        ? []
        : value.toString().split(',').map((e) => e.trim()).toList();
    String text(String key) => data[key]?.toString() ?? '';
    book
      ..author = text('author')
      ..number = num.tryParse(text('number_of_volume'))
      ..type = api.BookType.fromValue(data['type'])
      ..publisher = text('publisher')
      ..language = text('language') == 'und' ? '' : text('language')
      ..ageRating = text('age_rating')
      ..isbn = text('isbn').trim()
      ..description = text('description')
      ..genres = list(data['genre'])
      ..tags = list(data['tag'])
      ..released = DateTime.tryParse(text('release_date'))
      ..locked = {for (final name in list(data['locked'])) ?BookField.of(name)}
      ..seriesId = data['series'] is api.Series ? int.tryParse((data['series'] as api.Series).id) : book.seriesId
      ..page = read?.currentPage ?? 0
      ..maxPage = read?.maxPage ?? 0
      ..isStored = await _storage.ebookIsDownloaded(book.source)
      ..hasDetails = true;
    bookDataFetchedEvent.broadcast(Value(book));
    _changed();
  }

  void _copyDetails(Book from, Book to) {
    to
      ..cover = from.cover
      ..formats = {...from.formats, ...to.formats}
      ..isStored = from.isStored;
    if (!from.hasDetails) return;
    to
      ..hasDetails = true
      ..author = from.author
      ..number = from.number
      ..type = from.type
      ..publisher = from.publisher
      ..language = from.language
      ..ageRating = from.ageRating
      ..isbn = from.isbn
      ..description = from.description
      ..genres = from.genres
      ..tags = from.tags
      ..released = from.released
      ..locked = from.locked
      ..seriesId = from.seriesId
      ..page = from.page
      ..maxPage = from.maxPage;
  }

  Future<Uint8List?> coverOf(Book book) => book.cover ??= () async {
    try {
      return server == null ? await _storage.getCover(book.source) : await book.source.cover(maxWidth: 480);
    } catch (_) {
      return null; // the page draws one
    }
  }();

  /// The cover of the first volume, from the server; `null` lets the card show its first loaded volume.
  Future<Uint8List?> seriesCoverOf(Series series) => series.cover ??= () async {
    try {
      return await series.source.cover(maxWidth: 480);
    } catch (_) {
      return null;
    }
  }();

  // ------------------------------------------------------------------------- pins and appearance
}
