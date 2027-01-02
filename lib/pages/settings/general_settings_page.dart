import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show ServerSettings;

import '../../data/app_state.dart';
import '../../generated/i18n/app_localizations.dart';
import '../../l10n.dart';
import '../../widget/form/check.dart';
import '../../widget/form/app_field.dart';
import '../../widget/form/app_choice.dart';
import 'settings_form.dart';
import 'server_form.dart';

/// `scan_interval` in seconds. A value set elsewhere is added to the list.
Map<int, String> scanIntervals(AppLocalizations l, int current) => {
  0: l.scanNever,
  300: l.everyMinutes(5),
  900: l.everyMinutes(15),
  3600: l.everyHour,
  86400: l.everyDay,
  if (!const {0, 300, 900, 3600, 86400}.contains(current)) current: l.everyMinutes((current / 60).round()),
};

class GeneralSettingsPage extends StatelessWidget {
  const GeneralSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => ServerForm(builder: (settings) => _GeneralForm(settings));
}

class _GeneralForm extends StatefulWidget {
  const _GeneralForm(this.settings);

  final ServerSettings settings;

  @override
  State<_GeneralForm> createState() => _GeneralFormState();
}

class _GeneralFormState extends State<_GeneralForm> {
  late String _url = '${widget.settings.url ?? ''}';
  late int _interval = widget.settings.scanInterval ?? 0;
  late int _ttl = widget.settings.conversionTtl ?? 604800;
  late bool _keep = widget.settings.keepOriginal ?? true;
  final AppState state = GetIt.instance<AppState>();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const day = 86400;
    return SettingsForm(
      title: l.general,
      onSave: () => state.server!.getSettings().update(
        url: Uri.parse(_url),
        scanInterval: _interval,
        conversionTtl: _ttl,
        keepOriginal: _keep,
      ),
      children: [
        AppField(
          label: l.publicAddress,
          initial: _url,
          help: l.publicAddressHint,
          keyboard: TextInputType.url,
          validator: Check(l).url,
          onChanged: (v) => _url = v.trim(),
        ),
        AppChoice(
          label: l.scanInterval,
          value: _interval,
          options: scanIntervals(l, widget.settings.scanInterval ?? 0),
          onChanged: (v) => _interval = v,
        ),
        AppChoice(
          label: l.keepConversions,
          value: _ttl,
          options: {for (final days in {1, 7, 30, 90, (_ttl / day).ceil()}) days * day == _ttl ? _ttl : days * day: l.days(days)},
          onChanged: (v) => _ttl = v,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.keepOriginal),
          subtitle: Text(l.keepOriginalHint),
          value: _keep,
          onChanged: (v) => setState(() => _keep = v),
        ),
      ],
    );
  }
}
