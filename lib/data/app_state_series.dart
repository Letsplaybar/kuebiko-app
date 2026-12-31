part of 'app_state.dart';

/// Following, editing and deleting series.
extension AppStateSeries on AppState {
  /// Follows the series; again changes what to hear about.
  Future<void> follow(Series series, {bool? newVolumes, bool? releases}) async {
    await series.source.setFollow(newVolumes: newVolumes, releases: releases);
    followChanges++;
    seriesFollowedEvent.broadcast(Value(series));
  }

  Future<void> unfollow(Series series) async {
    await series.source.unfollow();
    followChanges++;
    seriesUnfollowedEvent.broadcast(Value(series));
  }

  // ----------------------------------------------------------------------------------- notifications (#19)

  /// Has the server load the details of the series again (#74); they come in the background.
  Future<void> refreshSeriesMetadata(Series series) async {
    final source = series.source;
    if (source is api.KuebikoSeries) await source.refreshMetadata();
  }

  /// Deletes a series on the server with its books and their files (#43).
  Future<void> deleteSeries(Series series) async {
    final books = series.books ?? await loadBooksOf(series, again: true);
    await series.source.delete();
    _series.remove(series.id);
    for (final book in books) {
      _books.remove(book.id);
      _reading.remove(book.id);
      _finished.remove(book.id);
      _unread.remove(book.id);
    }
    seriesDeletedEvent.broadcast(Value(series));
  }

  /// Saves the metadata of a series and exactly the given locks (#43). A new name also moves the folder of its
  /// volumes on the server, so their details are loaded again.
  Future<void> saveSeries(
    Series series, {
    required String name,
    required String author,
    required int? volumes,
    required api.BookType? type,
    required String language,
    required String publisher,
    required String ageRating,
    required List<String> genres,
    required String description,
    required Set<BookField> locked,
  }) async {
    final source = series.source
      ..name = name
      ..author = author.isEmpty ? null : author
      ..numberOfVolumes = volumes
      ..bookType = type
      ..language = language
      ..publisher = publisher
      ..ageRatingText = ageRating.isEmpty ? null : ageRating
      ..genres = genres
      ..description = description
      ..locked = [for (final field in locked) field.api];
    await source.update();
    for (final book in series.books ?? const <Book>[]) {
      unawaited(loadDetails(book, again: true).catchError((_) {}));
    }
    seriesSavedEvent.broadcast(Value(series));
  }

  // --------------------------------------------------------------------------------------- libraries
}
