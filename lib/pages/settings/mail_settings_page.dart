import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show ServerSettings;

import '../../data/app_state.dart';
import '../../data/models/mail_settings.dart';
import '../../l10n.dart';
import '../../widget/form/note.dart';
import '../../widget/form/mail_fields.dart';
import 'settings_form.dart';
import 'server_form.dart';

class MailSettingsPage extends StatelessWidget {
  const MailSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => ServerForm(builder: (settings) => _MailForm(settings));
}

class _MailForm extends StatefulWidget {
  const _MailForm(this.settings);

  final ServerSettings settings;

  @override
  State<_MailForm> createState() => _MailFormState();
}

class _MailFormState extends State<_MailForm> {
  late final MailSettings _mail = widget.settings.smtp == null
      ? MailSettings()
      : MailSettings.of(widget.settings.smtp!);

  @override
  Widget build(BuildContext context) {
    final AppState state = GetIt.instance<AppState>();
    final l = context.l10n;
    return SettingsForm(
      title: l.mail,
      onSave: () => state.server!.getSettings().update(smtpConfig: _mail.toConfig()),
      children: [Note(l.mailNote), MailFields(mail: _mail)],
    );
  }
}
