import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show ServerSettings;

import '../../data/app_state.dart';
import '../../widget/common/loaded.dart';

/// Loads the settings of the server for one of the forms below.
class ServerForm extends StatelessWidget {
  const ServerForm({super.key, required this.builder});

  final Widget Function(ServerSettings settings) builder;

  @override
  Widget build(BuildContext context) => Loaded(
    load: GetIt.instance<AppState>().serverSettings,
    builder: (context, settings, _) => builder(settings),
  );
}
