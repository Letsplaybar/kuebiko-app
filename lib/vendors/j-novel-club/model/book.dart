import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:kuebiko_client/kuebiko_client.dart';
import '../../unsupported.dart';

import '../http_client.dart';
import 'series.dart';

/// A volume of the library of the account: only owned ones are books, read as the EPUB J-Novel Club offers for them.
class JNovelClubBook with UnsupportedBook implements Book {
  final JNovelClubHttpClient _httpClient;
  final JNovelClubSeries series;

  /// `volume` of the entry of the library.
  final Map<String, dynamic> _volume;

  /// `downloads` of the entry: a novel has one EPUB, a manga one per size.
  final List<Map<String, dynamic>> _downloads;

  JNovelClubBook(this.series, this._volume, this._downloads, this._httpClient) : name = _volume['title'] ?? '';

  /// The id of J-Novel Club, e.g. `VOL-H5TWKBI`.
  String get volumeId => _volume['id'];

  /// Volumes are named with letters; the app needs numbers, the same on every start for the stored positions.
  @override
  int get id => stableId(volumeId);

  @override
  String name;

  num? get number => _volume['number'];

  static int stableId(String text) {
    // FNV-1a, positive and without 0
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return (hash & 0x7fffffff) + 1;
  }

  @override
  Future<Uint8List> cover({int? maxWidth, int? maxHeight}) async {
    final String? url = (_volume['cover'] as Map?)?['coverUrl'];
    if (url == null || url.isEmpty) {
      throw Exception('volume $volumeId has no cover');
    }
    Response res = await _httpClient.get(Uri.parse(url), responseType: ResponseType.bytes);
    return Uint8List.fromList(res.data);
  }

  @override
  Future<void> delete() {
    // no support
    throw UnimplementedError();
  }

  /// The link of the EPUB: of a manga the one for desktops, not the largest.
  Uri? get _link {
    final links = [for (final download in _downloads) if (download['type'] == 'EPUB') download];
    final chosen = links.where((download) => '${download['label']}'.contains('Desktop')).firstOrNull ?? links.firstOrNull;
    final link = Uri.tryParse(chosen?['link'] ?? '');
    if (link == null) return null;
    // the token in the link is the one of the moment the library was loaded; the api gets the current one as header
    return link.host == Uri.parse(JNovelClubHttpClient.baseDomain).host
        ? link.replace(queryParameters: {...link.queryParameters}..remove('access_token'))
        : link;
  }

  /// Always an EPUB, whatever [format] asks for.
  @override
  Future<KuebikoDownload> download([Formats? format]) async {
    final link = _link;
    if (link == null) {
      throw Exception('volume $volumeId has no EPUB');
    }
    Response res = await _httpClient.get(link, responseType: ResponseType.stream);
    final ResponseBody body = res.data;
    return KuebikoDownload(
      stream: body.stream,
      length: int.tryParse(res.headers.value(Headers.contentLengthHeader) ?? '') ?? 0,
      filename: '${_volume['slug'] ?? volumeId}.epub',
    );
  }

  /// J-Novel Club keeps how much of each part was read, 0 to 1. As pages: 100 per part.
  static const int pagesPerPart = 100;

  /// The parts of the volume with their completion, in the order of reading; loaded with the progress.
  List<({String id, double completion})>? _parts;

  Future<List<({String id, double completion})>> _loadParts() async {
    final answer = await _httpClient.getJson('/app/v2/volumes/$volumeId/parts');
    final raw = answer['parts'] is Map ? answer['parts']['parts'] : answer['parts'];
    final parts = [for (final part in (raw as List? ?? const [])) Map<String, dynamic>.from(part)]
      ..sort((a, b) => ((a['number'] as num?) ?? 0).compareTo((b['number'] as num?) ?? 0));
    return _parts = [
      for (final part in parts)
        (id: '${part['id']}', completion: ((part['progress'] as num?) ?? 0).toDouble().clamp(0.0, 1.0)),
    ];
  }

  @override
  Future<Progress> getProgress() async {
    final parts = await _loadParts();
    if (parts.isEmpty) {
      // a volume only sold as ebook has no parts to keep a position in
      throw Exception('volume $volumeId has no parts');
    }
    final read = parts.fold<double>(0, (sum, part) => sum + part.completion);
    return Progress(currentPage: (read * pagesPerPart).round(), maxPage: parts.length * pagesPerPart);
  }

  @override
  Future<Map> metadata() async => {
    'name': name,
    'author': '',
    'description': _volume['description'] ?? '',
    'series': series.name,
    'number_of_volume': number,
    'publisher': series.publisher,
    'language': series.language,
    'genre': series.genre,
    'tag': null,
    'age_rating': series.ageRating,
    'release_date': _volume['publishing'],
    'type': series.bookType?.value,
  };

  /// The position in the whole volume as completion of its parts: the ones before are read, the one of the position
  /// partly, the ones after not. Only parts whose completion changes are sent, so mostly the one being read.
  @override
  Future<void> setProgress(Progress progress) async {
    final parts = _parts ?? await _loadParts();
    if (parts.isEmpty || progress.maxPage <= 0) return;
    final position = (progress.currentPage / progress.maxPage).clamp(0.0, 1.0) * parts.length;
    for (final (index, part) in parts.indexed) {
      // two places, like the official reader sends it; this also keeps the rounding noise of doubles out
      final completion = ((position - index).clamp(0.0, 1.0) * 100).round() / 100;
      if ((completion - part.completion).abs() < 0.005) continue;
      // the official reader sends the bare number
      await _httpClient.put('/app/v2/me/completion/${part.id}', completion);
      parts[index] = (id: part.id, completion: completion);
    }
  }
}
