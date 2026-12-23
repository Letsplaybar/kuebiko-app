import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show ServerSettings;

import '../../data/app_scope.dart';
import '../../widget/common/loaded.dart';

/// Loads the settings of the server for one of the forms below.
class ServerForm extends StatelessWidget {
  const ServerForm({required this.builder});

  final Widget Function(ServerSettings settings) builder;

  @override
  Widget build(BuildContext context) => Loaded(
    load: AppScope.read(context).serverSettings,
    builder: (context, settings, _) => builder(settings),
  );
}
