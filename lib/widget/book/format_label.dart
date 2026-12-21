import 'package:kuebiko_client/kuebiko_client.dart' show Formats;

extension FormatLabel on Formats {
  String get label => name.toUpperCase();
}
