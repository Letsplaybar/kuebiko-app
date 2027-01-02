part of 'app_state.dart';

/// What can be done with a book: keep it on the device, read, download, convert, edit, delete.
extension AppStateBooks on AppState {
  /// Loads a book onto this device. A format other than EPUB is converted on the server first.
  Stream<double?> store(Book book) async* {
    if (book.isStored || await _storage.ebookIsDownloaded(book.source)) {
      book.isStored = true;
      return;
    }
    if (server != null && !book.formats.contains(api.Formats.epub)) {
      yield null;
      await convert(book, api.Formats.epub);
    }
    yield 0;
    yield* _storage.downloadEbook(book.source);
    book.isStored = true;
    bookStoredOnDeviceEvent.broadcast(Value(book));
  }

  Future<void> removeFromDevice(Book book) async {
    await _storage.deleteEbook(book.source);
    book.isStored = false;
    bookRemovedFromDeviceEvent.broadcast(Value(book));
  }

  /// The reader calls this on every page.
  Future<void> savePosition(Book book, int position, int total) async {
    final saved = await progress.save(book.source, position, total, serverMaxPage: progress.syncsWithServer ? book.maxPage : 0);
    book
      ..page = saved.currentPage
      ..maxPage = saved.maxPage
      ..listedAsFinished = false
      ..listedAsReading = false;
    final id = book.id;
    _reading.remove(id);
    _finished.remove(id);
    _unread.remove(id);
    (book.isFinished
            ? _finished
            : book.isReading
            ? _reading
            : _unread)
        .insert(0, id);
    await _rememberRead(book);
    positionSavedEvent.broadcast(Values(book, position));
  }

  /// Marks a book as read or as unread without opening it. Without a page count on the server a book never
  /// counts as finished there; the position is kept all the same.
  Future<void> markRead(Book book, {required bool read}) async {
    await loadDetails(book);
    final total = book.maxPage > 0 ? book.maxPage : 1;
    await savePosition(book, read ? total : 0, total);
  }

  /// Saves the file of a book where the user wants it; a browser puts it into its downloads.
  /// The file goes to the disk piece by piece where the platform can do that (#68); only a browser needs it whole.
  Future<bool> download(Book book, api.Formats format) async {
    final file = await book.source.download(format);
    final name = file.filename ?? '${book.name}.${format.name}';
    if (FilePicker.supportsSaveFileFromStream) {
      final saved = await FilePicker.saveFileFromStream(
        fileName: name,
        data: file.stream.map((chunk) => chunk is Uint8List ? chunk : Uint8List.fromList(chunk)),
      );
      return web || saved != null;
    }
    final bytes = BytesBuilder(copy: false);
    await file.stream.forEach(bytes.add);
    final saved = await FilePicker.saveFile(fileName: name, bytes: bytes.takeBytes());
    return web || saved != null;
  }

  /// Starts a conversion and waits for it.
  Future<void> convert(Book book, api.Formats format) async {
    var conversion = await book.source.startConversion(format);
    unawaited(loadTasks().catchError((_) {}));
    while (conversion.status?.isFinished != true) {
      await Future<void>.delayed(AppState.pollInterval);
      conversion = await book.source.conversionStatus(conversion.convertId!);
    }
    if (conversion.status != api.JobStatus.completed) {
      throw ConversionFailed(conversion.error);
    }
    book.formats.add(format);
    unawaited(loadTasks().catchError((_) {}));
    conversionFinishedEvent.broadcast(Values(book, conversion));
  }

  Future<void> saveMetadata(
    Book book, {
    required String name,
    required String author,
    required int? seriesId,
    required num? number,
    required api.BookType? type,
    required String publisher,
    required String language,
    required String ageRating,
    required String description,
    required List<String> genres,
    required List<String> tags,
    required DateTime? released,
    required Set<BookField> locked,
    String? isbn,
  }) async {
    await book.source.update(
      name: name,
      author: author,
      series: seriesId,
      numberOfVolume: number,
      type: type,
      publisher: publisher,
      language: language.isEmpty ? null : language,
      ageRating: ageRating,
      description: description,
      genre: genres,
      tag: tags,
      releaseDate: released,
      isbn: isbn,
      locked: [for (final field in locked) field.api],
    );
    final oldSeries = book.seriesId;
    await loadDetails(book, again: true);
    for (final id in {oldSeries, book.seriesId}) {
      _series[id]?.books = null;
    }
    bookMetadataSavedEvent.broadcast(Value(book));
  }

  Future<void> renewMetadataOf(Book book) async {
    await book.source.renewMetadata();
    await loadTasks();
  }

  /// Deletes a book on the server, or a local one with everything that belongs to it.
  Future<void> deleteBook(Book book) async {
    await book.source.delete();
    if (client is! LocalClient && await _storage.ebookIsDownloaded(book.source)) {
      await _storage.deleteEbook(book.source);
    }
    _books.remove(book.id);
    for (final list in [_reading, _unread, _finished]) {
      list.remove(book.id);
    }
    _series[book.seriesId]?.books?.remove(book);
    bookDeletedEvent.broadcast(Value(book));
  }

  // --------------------------------------------------------------------------------------- following (#31)
}
