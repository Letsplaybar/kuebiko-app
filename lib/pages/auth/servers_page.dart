import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show Client, KuebikoClient;

import '../../data/app_state.dart';
import '../../l10n.dart';
import '../../vendors/j-novel-club/model/client.dart';
import '../../vendors/local/model/client.dart';
import '../../vendors/tiger-translations/model/client.dart';
import '../../widget/common/feedback.dart';
import 'auth_frame.dart';

/// All servers and providers of this device. One is open at a time.
class ServersPage extends StatefulWidget {
  const ServersPage({super.key});

  @override
  State<ServersPage> createState() => _ServersPageState();
}

class _ServersPageState extends State<ServersPage> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    // removed here with the cross; the chosen one also changes the phase
    state.clientRemovedEvent.subscribe(_update);
  }

  @override
  void dispose() {
    state.clientRemovedEvent.unsubscribe(_update);
    super.dispose();
  }

  void _update(_) {
    if (mounted) setState(() {});
  }

  static IconData _icon(Client client) => switch (client) {
    KuebikoClient() => Icons.dns_outlined,
    LocalClient() => Icons.smartphone,
    _ => Icons.auto_stories_outlined,
  };

  static String _kind(BuildContext context, Client client) => switch (client) {
    KuebikoClient() => client.getConfig().baseUrl.host,
    LocalClient() => context.l10n.localServer,
    JNovelClubClient() => 'J-Novel Club',
    TigerTranslationsClient() => 'Tiger Translations',
    _ => '',
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;

    Widget add(IconData icon, String label, String target) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(target),
    );

    return AuthFrame(
      title: l.serverSelection,
      children: [
        for (final MapEntry(key: name, value: client) in state.clients.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Icon(_icon(client)),
                title: Text(name),
                subtitle: Text(_kind(context, client)),
                selected: name == state.clientName,
                trailing: IconButton(
                  tooltip: l.removeNamed(name),
                  icon: const Icon(Icons.close),
                  onPressed: () async {
                    final sure = await confirm(
                      context,
                      title: l.removeClientTitle(name),
                      text: client is LocalClient ? l.removeLocalClientText : l.removeClientText,
                      action: l.remove,
                    );
                    if (sure && context.mounted) await attempt(context, () => state.remove(name));
                  },
                ),
                onTap: () {
                  context.go('/');
                  state.select(name);
                },
              ),
            ),
          ),
        if (state.clients.isEmpty) Text(l.noServersText, style: text.bodyMedium),
        const SizedBox(height: 18),
        Text(l.addServer, style: text.titleLarge),
        add(Icons.dns_outlined, l.kuebikoServer, '/login'),
        add(Icons.smartphone, l.localServer, '/servers/add/local'),
        add(Icons.auto_stories_outlined, 'J-Novel Club', '/servers/add/jNovelClub'),
        add(Icons.auto_stories_outlined, 'Tiger Translations', '/servers/add/tigerTranslations'),
      ],
    );
  }
}
