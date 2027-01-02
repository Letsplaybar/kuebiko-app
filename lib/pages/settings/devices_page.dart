import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n.dart';
import '../../widget/common/feedback.dart';
import '../../widget/common/loaded.dart';
import '../admin/admin_page.dart';
import '../../data/app_state.dart';

class DevicesPage extends StatelessWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = GetIt.instance<AppState>();
    final l = context.l10n;
    final material = MaterialLocalizations.of(context);
    return Loaded(
      load: state.devices,
      builder: (context, devices, reload) => AdminPage(
        title: l.devices,
        backTo: ('/settings', l.settings),
        children: [
          for (final device in devices) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.devices_outlined),
              title: Text(device.client),
              subtitle: Text(
                [
                  if (state.isThisDevice(device)) l.thisDevice,
                  if (device.created != null) l.loggedInSince(material.formatMediumDate(device.created!.toLocal())),
                ].join(' · '),
              ),
              trailing: state.isThisDevice(device)
                  ? null
                  : TextButton(
                      onPressed: () async {
                        if (await attempt(context, () => state.logoutDevice(device), done: l.deviceLoggedOut)) reload();
                      },
                      child: Text(l.logout),
                    ),
            ),
            const Divider(),
          ],
        ],
      ),
    );
  }
}
