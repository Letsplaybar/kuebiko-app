import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show User;

import '../../dialogs/user_dialog.dart';
import '../../l10n.dart';
import '../../widget/common/feedback.dart';
import '../../widget/common/loaded.dart';
import 'admin_page.dart';
import '../../data/app_state.dart';

class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = GetIt.instance<AppState>();
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Loaded(
      load: state.users,
      builder: (context, users, reload) {
        final admins = users.where((u) => u.isAdmin).length;
        Future<void> edit(User? user) async {
          final changed = await showDialog<bool>(
            context: context,
            builder: (_) => UserDialog(user: user, isLastAdmin: user != null && user.isAdmin && admins == 1),
          );
          if (changed == true) reload();
        }

        return AdminPage(
          title: l.users,
          trailing: FilledButton.icon(
            onPressed: () => edit(null),
            icon: const Icon(Icons.person_add_alt),
            label: Text(l.createAccount),
          ),
          children: [
            for (final user in users) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: scheme.secondaryContainer,
                  foregroundColor: scheme.onSecondaryContainer,
                  child: Text(user.name.isEmpty ? '?' : user.name.characters.first.toUpperCase()),
                ),
                title: Text(user.name),
                subtitle: Text(user.email),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(user.isAdmin ? l.admin : l.user, style: Theme.of(context).textTheme.bodySmall),
                    IconButton(
                      tooltip: l.editNamed(user.name),
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => edit(user),
                    ),
                    // for a user who lost the second factor (#20)
                    IconButton(
                      tooltip: l.twoFactorReset,
                      icon: const Icon(Icons.lock_reset),
                      onPressed: () async {
                        final sure = await confirm(
                          context,
                          title: l.twoFactorReset,
                          text: l.twoFactorResetText(user.name),
                          action: l.twoFactorReset,
                        );
                        if (!sure || !context.mounted) return;
                        await attempt(context, () => state.server!.twoFactor.reset(user.id), done: l.twoFactorResetDone(user.name));
                      },
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
          ],
        );
      },
    );
  }
}
