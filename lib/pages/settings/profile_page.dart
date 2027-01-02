import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n.dart';
import '../../widget/form/check.dart';
import '../../widget/form/app_field.dart';
import 'settings_form.dart';
import '../../data/app_state.dart';

/// Every change needs the current password.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final AppState state = GetIt.instance<AppState>();
  String? _name;
  String? _email;
  String? _anilist;
  String _newPassword = '';
  String _password = '';

  @override
  void initState() {
    super.initState();
    // the form waits for the user while the lists load
    state.currentUserChangedEvent.subscribe(_userChanged);
  }

  @override
  void dispose() {
    state.currentUserChangedEvent.unsubscribe(_userChanged);
    super.dispose();
  }

  void _userChanged(_) {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final check = Check(l);
    final user = state.user;
    if (user == null) return const Center(child: CircularProgressIndicator());
    return SettingsForm(
      title: l.profile,
      onSave: () => state.saveProfile(
        name: _name ?? user.name,
        email: _email ?? user.email,
        anilist: _anilist ?? user.anilistName ?? '',
        newPassword: _newPassword,
        password: _password,
      ),
      children: [
        AppField(label: l.name, initial: user.name, validator: check.required, onChanged: (v) => _name = v.trim()),
        AppField(
          label: l.email,
          initial: user.email,
          keyboard: TextInputType.emailAddress,
          validator: check.email,
          onChanged: (v) => _email = v.trim(),
        ),
        AppField(
          label: l.optional(l.anilistName),
          initial: user.anilistName ?? '',
          onChanged: (v) => _anilist = v.trim(),
        ),
        Text(l.changePassword, style: Theme.of(context).textTheme.titleLarge),
        AppField(
          label: l.newPassword,
          secret: true,
          help: l.newPasswordHint,
          validator: check.newPassword,
          onChanged: (v) => _newPassword = v,
        ),
        AppField(
          label: l.newPasswordConfirmation,
          secret: true,
          validator: (v) => (v ?? '') == _newPassword ? null : l.passwordNotEqual,
          onChanged: (_) {},
        ),
        const Divider(),
        AppField(
          label: l.currentPassword,
          secret: true,
          help: l.currentPasswordHint,
          validator: check.required,
          onChanged: (v) => _password = v,
        ),
      ],
    );
  }
}
