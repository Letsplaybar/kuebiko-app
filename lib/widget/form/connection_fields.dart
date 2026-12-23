import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../data/models/connection.dart';
import '../../l10n.dart';
import 'check.dart';
import 'app_field.dart';
import 'field_column.dart';
import 'field_pair.dart';
import 'note.dart';

/// Database or Redis, in the setup and in the settings. A connection from the environment of the
/// server is only shown: the server rejects changes to it.
class ConnectionFields extends StatelessWidget {
  const ConnectionFields({super.key, required this.connection, required this.isRedis});

  final Connection connection;
  final bool isRedis;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final check = Check(l);
    final c = connection;
    if (c.fromEnvironment) {
      // before the setup the server only tells that there is a connection
      return Note(
        c.host.isEmpty ? l.connectionFixedSetup : l.connectionFixed('${c.host}:${c.port}'),
        icon: Icons.check_circle_outline,
      );
    }
    return FieldColumn(
      children: [
        FieldPair(
          flex: const (3, 1),
          AppField(
            label: l.server,
            initial: c.host,
            hint: isRedis ? 'redis.example.org' : 'db.example.org',
            validator: check.required,
            onChanged: (v) => c.host = v.trim(),
          ),
          AppField(
            label: l.port,
            initial: '${c.port}',
            keyboard: TextInputType.number,
            validator: check.port,
            onChanged: (v) => c.port = int.tryParse(v) ?? c.port,
          ),
        ),
        if (isRedis)
          FieldPair(
            AppField(
              label: l.optional(l.password),
              initial: c.password,
              secret: true,
              onChanged: (v) => c.password = v,
            ),
            AppField(
              label: l.databaseNumber,
              initial: c.database,
              keyboard: TextInputType.number,
              validator: check.required,
              onChanged: (v) => c.database = v,
            ),
          )
        else ...[
          AppField(
            label: l.databaseName,
            initial: c.database,
            validator: check.required,
            onChanged: (v) => c.database = v.trim(),
          ),
          FieldPair(
            AppField(
              label: l.user,
              initial: c.username,
              validator: check.required,
              onChanged: (v) => c.username = v.trim(),
            ),
            AppField(label: l.password, initial: c.password, secret: true, onChanged: (v) => c.password = v),
          ),
        ],
      ],
    );
  }
}
