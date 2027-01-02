import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:kuebiko_client/kuebiko_client.dart';

import '../../unsupported.dart';
import '../../../services/ebook/chapter_book.dart';
import '../../../services/ebook/html_book.dart';
import '../../../services/ebook/html_reader.dart';
import '../http_client.dart';
import 'chapter.dart';
import 'content_loader.dart';
import 'series.dart';

/// tiger translations has no volumes, so every chapter is a book of its own
class TigerTranslationsBook with UnsupportedBook implements HtmlBook, ChapterBook {
  final TigerTranslationsHttpClient _httpClient;
  final TigerTranslationsContentLoader _contentLoader;
  final TigerTranslationsSeries series;
  final TigerTranslationsChapter chapter;
  final String? _coverUrl;

  @override
  String name;

  TigerTranslationsBook(this.series, this.chapter, this._coverUrl, this._httpClient)
      : _contentLoader = TigerTranslationsContentLoader(_httpClient),
        name = chapter.title;

  /// the wordpress id of the chapter; posts and pages share the same id space in wordpress.
  /// negative like the chapters that were read as parts of a bundle before, so their progress stays
  @override
  int get id => -chapter.id;

  @override
  Future<Uint8List> cover({int? maxWidth, int? maxHeight}) async {
    if (_coverUrl == null) {
      throw Exception('book $id has no cover');
    }
    Response res = await _httpClient.get(Uri.parse(_coverUrl), responseType: ResponseType.bytes);
    return Uint8List.fromList(res.data);
  }

  @override
  Future<void> delete() {
    // no support
    throw UnimplementedError();
  }

  /// the chapter is always delivered as html document for the [HtmlReader], independent of the format
  @override
  Future<KuebikoDownload> download([Formats? format]) => _contentLoader.download([chapter]);

  @override
  Future<Progress> getProgress() {
    // progress is only saved locally
    throw UnimplementedError();
  }

  @override
  Future<Map> metadata() async => {
    'name': name,
    'author': series.author,
    'description': series.description,
    'series': series.name,
    // the place in the series, also for the next chapter in the reader
    'number_of_volume': chapter.number,
    'publisher': series.publisher,
    'language': series.language,
    'genre': null,
    'tag': null,
    'age_rating': null,
    'release_date': chapter.date.toIso8601String(),
    'type': series.type
  };

  @override
  Future<void> setProgress(Progress progress) async {
    // progress is only saved locally
  }
}
