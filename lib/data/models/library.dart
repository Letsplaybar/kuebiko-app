import 'package:kuebiko_client/kuebiko_client.dart' as api;

class Library {
  Library({required this.id, required this.name, required this.source});

  final int id;
  String name;

  /// `null` for providers without libraries. They get one that holds all their series.
  final api.Library? source;

  String get path => source?.path ?? '';

  /// Whether the user may upload here (#30); the server says so per library.
  bool get canUpload => source?.canUpload ?? false;
}
