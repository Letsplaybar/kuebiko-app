import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_state.dart';
import '../../l10n.dart';
import '../../widget/common/loaded.dart';
import '../../widget/form/field_column.dart';
import '../../widget/form/note.dart';
import '../../widget/form/connection_fields.dart';
import '../admin/admin_page.dart';
import 'settings_form.dart';

class ConnectionsPage extends StatelessWidget {
  const ConnectionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = GetIt.instance<AppState>();
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return Loaded(
      load: state.connections,
      builder: (context, connections, _) {
        final fields = [
          Text(l.databaseMysql, style: text.titleLarge),
          ConnectionFields(connection: connections.mysql, isRedis: false),
          Text('Redis', style: text.titleLarge),
          ConnectionFields(connection: connections.redis, isRedis: true),
        ];
        if (connections.mysql.fromEnvironment && connections.redis.fromEnvironment) {
          return AdminPage(
            title: l.connections,
            backTo: ('/settings', l.settings),
            maxWidth: 600,
            children: [FieldColumn(children: fields)],
          );
        }
        return SettingsForm(
          title: l.connections,
          saved: l.connectionsSaved,
          onSave: () => state.server!.getSettings().update(
            mysqlConfig: connections.mysql.toMysql(),
            redisConfig: connections.redis.toRedis(),
          ),
          children: [...fields, Note(l.connectionsNote)],
        );
      },
    );
  }
}
