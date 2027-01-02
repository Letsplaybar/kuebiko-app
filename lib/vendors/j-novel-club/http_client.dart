import 'dart:convert';

import 'package:dio/dio.dart';

import '../../cache/storage.dart';
import '../../services/client/client_service.dart';
import 'exceptions/invalid_credentials.dart';
import 'exceptions/missing_credentials.dart';
import 'exceptions/too_many_logins.dart';
import 'model/client.dart';

class JNovelClubHttpClient {
  static const String baseDomain = 'https://labs.j-novel.club';
  static const String _apiHost = 'labs.j-novel.club';

  // Cloudflare turns away unknown signatures, e.g. the default ones of http libraries
  static const String _userAgent = 'Kuebiko/1.0';

  final Dio _client;
  late String token;

  /// [dio] only for tests, which answer for the website.
  JNovelClubHttpClient([Dio? dio])
      : _client = dio ??
            Dio(BaseOptions(
              // a website that does not answer would keep the pages waiting for ever
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 30),
            ));

  /// The sign-in running because a token ran out; the other requests wait for it instead of signing in themselves.
  Future<void>? _renewing;
  late String _name;
  String get _emailKey => "j-novel-club.$_name.username";
  String get _passwordKey => "j-novel-club.$_name.password";

  static Future<JNovelClubClient> login(String email, String password, String localName, {Dio? dio}) async {
    JNovelClubHttpClient httpClient = JNovelClubHttpClient(dio);
    await httpClient._login(email, password);
    httpClient._name = localName;
    JNovelClubClient client = JNovelClubClient(httpClient);
    await ClientService.service.addClient(client, localName);

    await storage.write(key: httpClient._emailKey, value: email);
    await storage.write(key: httpClient._passwordKey, value: password);
    return client;
  }

  static JNovelClubHttpClient fromToken(String token, String localName, {Dio? dio}) {
    JNovelClubHttpClient client = JNovelClubHttpClient(dio);
    client._name = localName;
    client.token = token;
    return client;
  }

  Future<void> _login(String email, String password) async {
    Response response = await _client.post(
      '$baseDomain/app/v2/auth/login?format=json',
      data: jsonEncode({"login": email, "password": password, "slim": true}),
      options: Options(
        headers: {'User-Agent': _userAgent, 'Content-Type': 'application/json'},
        validateStatus: _validateStatus,
      ),
    );
    switch (response.statusCode) {
      case 200 || 201:
        token = _json(response.data)["id"];
      // a wrong password or an unknown user
      case 401 || 404:
        throw InvalidCredentialsException();
      case 429:
        throw TooManyLoginsException();
      default:
        throw DioException.badResponse(statusCode: response.statusCode!, requestOptions: response.requestOptions, response: response);
    }
  }

  /// A token that ran out: signs in again with the stored credentials and keeps the new token for the next start.
  /// [used] is the token the request was sent with: when another request renewed it meanwhile, it is only sent again.
  Future<void> _renewToken(String used) async {
    if (token != used) return;
    await (_renewing ??= _signInAgain().whenComplete(() => _renewing = null));
  }

  Future<void> _signInAgain() async {
    String? email = await storage.read(key: _emailKey);
    String? password = await storage.read(key: _passwordKey);
    if (email == null || password == null) {
      throw MissingCredentialsException();
    }
    await _login(email, password);
    await ClientService.service.saveClient(_name);
  }

  static dynamic _json(dynamic data) => data is String ? jsonDecode(data) : data;

  bool _validateStatus(int? status) {
    return (status ?? 500) < 500;
  }

  /// Only the api gets the token; download links of other hosts carry their own.
  Options _options(Uri path, ResponseType responseType) => Options(
    headers: {
      'User-Agent': _userAgent,
      if (path.host == _apiHost) 'Authorization': 'Bearer $token',
    },
    responseType: responseType,
    validateStatus: _validateStatus,
  );

  Future<Response> get(Uri path, {ResponseType responseType = ResponseType.json}) async {
    final used = token;
    Response response = await _client.getUri(path, options: _options(path, responseType));
    if (response.statusCode == 401 && path.host == _apiHost) {
      await _renewToken(used);
      response = await _client.getUri(path, options: _options(path, responseType));
    }
    if ((response.statusCode ?? 500) >= 400) {
      throw DioException.badResponse(statusCode: response.statusCode!, requestOptions: response.requestOptions, response: response);
    }
    return response;
  }

  /// Sends [body] as json, e.g. the completion of a part; a token that ran out is renewed like for [get].
  Future<Response> put(String path, Object body) async {
    Uri uri = Uri.parse('$baseDomain$path');
    Future<Response> send() => _client.putUri(
      uri,
      data: jsonEncode(body),
      options: _options(uri, ResponseType.plain).copyWith(contentType: Headers.jsonContentType),
    );
    final used = token;
    Response response = await send();
    if (response.statusCode == 401) {
      await _renewToken(used);
      response = await send();
    }
    if ((response.statusCode ?? 500) >= 400) {
      throw DioException.badResponse(statusCode: response.statusCode!, requestOptions: response.requestOptions, response: response);
    }
    return response;
  }

  /// Ends the session at J-Novel Club and forgets the stored login; the session may already be gone.
  Future<void> logout() async {
    try {
      final uri = Uri.parse('$baseDomain/app/v2/auth/logout');
      await _client.postUri(uri, options: _options(uri, ResponseType.plain));
    } catch (_) {
      // not reachable: the credentials on this device go anyway
    }
    await storage.delete(key: _emailKey);
    await storage.delete(key: _passwordKey);
  }

  /// The answer of the api as json.
  Future<Map<String, dynamic>> getJson(String path, [Map<String, dynamic> query = const {}]) async {
    Uri uri = Uri.parse('$baseDomain$path').replace(
      queryParameters: {'format': 'json', ...query.map((key, value) => MapEntry(key, value.toString()))},
    );
    Response response = await get(uri);
    return Map<String, dynamic>.from(_json(response.data));
  }
}
