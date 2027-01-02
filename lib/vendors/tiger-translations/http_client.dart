import 'dart:convert';

import 'package:dio/dio.dart';

import '../../services/storage/limited.dart';

class TigerTranslationsHttpClient {
  static const String baseDomain = 'https://tigertranslations.org';
  // maximum page size of the wordpress rest api
  static const int maxPerPage = 100;

  final Dio _client = Dio();

  Future<Response> get(Uri path, {ResponseType responseType = ResponseType.json}) {
    return _client.getUri(path, options: Options(responseType: responseType));
  }

  Uri api(String endpoint, [Map<String, dynamic>? query]) {
    return Uri.parse('$baseDomain/wp-json/wp/v2/$endpoint').replace(
      queryParameters: query?.map((key, value) => MapEntry(key, value.toString()))
    );
  }

  /// requests a single page of a wordpress collection endpoint
  Future<List<Map<String, dynamic>>> getList(String endpoint, Map<String, dynamic> query) async {
    Response res = await get(api(endpoint, query));
    List data = res.data is List ? res.data : jsonDecode(res.data);
    return data.cast<Map<String, dynamic>>();
  }

  /// how many pages of a collection are requested at the same time
  static const int parallelPages = 4;

  /// requests all pages of a wordpress collection endpoint: the first one tells how many there are, the others are
  /// requested side by side, a few at a time, and kept in their order
  Future<List<Map<String, dynamic>>> getAll(String endpoint, Map<String, dynamic> query) async {
    Future<(Response, List<Map<String, dynamic>>)> page(int number) async {
      Response res = await get(api(endpoint, {
        ...query,
        'per_page': maxPerPage,
        'page': number
      }));
      List data = res.data is List ? res.data : jsonDecode(res.data);
      return (res, data.cast<Map<String, dynamic>>());
    }

    final (first, elements) = await page(1);
    final int totalPages = int.tryParse(first.headers.value('x-wp-totalpages') ?? '') ?? 1;
    final rest = List<List<Map<String, dynamic>>>.filled(totalPages > 1 ? totalPages - 1 : 0, const []);
    Object? failure;
    await runLimited([for (int number = 2; number <= totalPages; number++) number], parallelPages, (number) async {
      try {
        rest[number - 2] = (await page(number)).$2;
      } catch (error) {
        failure ??= error;
      }
    });
    // a missing page would leave chapters out without a word
    if (failure != null) throw failure!;
    return [...elements, for (final list in rest) ...list];
  }
}
