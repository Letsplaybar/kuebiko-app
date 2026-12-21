import 'dart:typed_data';

import 'package:kuebiko_client/kuebiko_client.dart' as api;

import 'book_sort.dart';
import 'book_field.dart';

class Book {
  Book({required this.id, required this.libraryId, required this.source});

  final int id;
  final int libraryId;
  final api.Book source;

  /// Whether the fields below were loaded.
  bool hasDetails = false;

  int? seriesId;
  String author = '';
  num? number;
  api.BookType? type;
  String publisher = '';
  String language = '';
  String ageRating = '';

  /// As stored on the server (#63); empty without one.
  String isbn = '';
  String description = '';
  List<String> genres = [];
  List<String> tags = [];
  DateTime? released;
  Set<BookField> locked = {};

  int page = 0;
  int maxPage = 0;

  /// From the lists of the server, known before the page numbers.
  bool listedAsReading = false;
  bool listedAsFinished = false;

  /// Places in the sorted lists of the server.
  final Map<BookSort, int> ranks = {};

  /// Formats that can be downloaded now; the others have to be converted first.
  Set<api.Formats> formats = {};

  /// The file is on this device.
  bool isStored = false;

  Future<Uint8List?>? cover;

  String get name => source.name;

  bool get isFinished => listedAsFinished || (maxPage > 0 && page >= maxPage);
  bool get isReading => !isFinished && (listedAsReading || page > 0);
  double get progress => maxPage == 0 ? 0 : (page / maxPage).clamp(0, 1).toDouble();

  List<api.Formats> get convertible => [
    for (final format in bookFormats)
      if (!formats.contains(format)) format,
  ];
}
