import 'dart:typed_data';

import 'package:kuebiko_client/kuebiko_client.dart' as api;

import 'book.dart';

class Series {
  Series({required this.id, required this.libraryId, required this.source});

  final int id;
  final int libraryId;
  final api.Series source;

  String get name => source.name;
  String get author => source.author ?? '';

  /// In the order of the volumes; `null` until they are loaded.
  List<Book>? books;

  /// The cover of the series (#24), once asked for.
  Future<Uint8List?>? cover;
}
