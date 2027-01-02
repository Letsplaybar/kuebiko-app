import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_state.dart';
import '../../data/models/connection.dart';
import '../../data/models/mail_settings.dart';
import '../../l10n.dart';
import '../../widget/common/feedback.dart';
import '../../widget/form/check.dart';
import '../../widget/form/app_field.dart';
import '../../widget/form/app_choice.dart';
import '../../widget/form/field_column.dart';
import '../../widget/form/note.dart';
import '../../widget/form/connection_fields.dart';
import '../../widget/form/mail_fields.dart';
import '../settings/general_settings_page.dart' show scanIntervals;
import 'setup_step.dart';
import 'setup_step_list.dart';
import 'setup_step_bar.dart';
import 'setup_command.dart';
import 'setup_summary.dart';

/// First setup of a server (POST /v1/setup), only in the web app and only locally. Everything is
/// sent at the end in one request; the server tests the connections before it stores them.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key});

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  final _form = GlobalKey<FormState>();
  final _mail = MailSettings();
  SetupStep _step = SetupStep.token;
  String _token = '';
  String _name = '';
  String _email = '';
  String _password = '';
  bool _useMail = false;
  bool _running = false;
  String _anilistToken = '';
  String _anisearchToken = '';
  int _interval = 900;
  late final AppState state;
  late String _url;
  late final Connection _mysql = _connection('mysql', Connection.mysql());
  late final Connection _redis = _connection('redis', Connection.redis());

  /// What the server was started with is not asked for, it would be rejected.
  Connection _connection(String kind, Connection empty) =>
      state.setupConnections[kind] == 'environment'
      ? Connection(port: empty.port, fromEnvironment: true)
      : empty;

  @override
  void initState() {
    state = GetIt.instance<AppState>();
    _url = state.origin.origin;
    super.initState();
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    if (_step == SetupStep.finish) {
      _finish();
    } else {
      setState(() => _step = SetupStep.values[_step.index + 1]);
    }
  }

  Future<void> _finish() async {
    setState(() => _running = true);
    await attempt(
      context,
      () => state.setup(
        token: _token,
        name: _name,
        email: _email,
        password: _password,
        url: Uri.parse(_url),
        scanInterval: _interval,
        mysql: _mysql,
        redis: _redis,
        anilistToken: _anilistToken,
        anisearchToken: _anisearchToken,
        mail: _useMail ? _mail : null,
      ),
      done: context.l10n.setupDone,
    );
    if (mounted) setState(() => _running = false);
  }

  List<Widget> _fields() {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final check = Check(l);
    String describe(Connection c) => c.fromEnvironment ? l.alreadyConnected : '${c.host}:${c.port}';
    switch (_step) {
      case SetupStep.token:
        return [
          Text(l.setupTokenText, style: const TextStyle(height: 1.5)),
          const SetupCommand('Docker Compose', 'docker compose logs init'),
          const SetupCommand('Kubernetes', 'kubectl logs job/kuebiko-init'),
          AppField(
            label: l.setupToken,
            initial: _token,
            validator: check.required,
            onChanged: (v) => _token = v.trim(),
            onSubmitted: _next,
          ),
        ];
      case SetupStep.connections:
        return [
          Text(l.databaseMysql, style: text.titleLarge),
          ConnectionFields(connection: _mysql, isRedis: false),
          const SizedBox(height: 4),
          Text('Redis', style: text.titleLarge),
          ConnectionFields(connection: _redis, isRedis: true),
        ];
      case SetupStep.admin:
        return [
          AppField(label: l.name, initial: _name, validator: check.required, onChanged: (v) => _name = v.trim()),
          AppField(
            label: l.email,
            initial: _email,
            help: l.emailHint,
            keyboard: TextInputType.emailAddress,
            validator: check.email,
            onChanged: (v) => _email = v.trim(),
          ),
          AppField(
            label: l.password,
            initial: _password,
            secret: true,
            help: l.passwordRules,
            validator: check.password,
            onChanged: (v) => _password = v,
          ),
          AppField(
            label: l.repeatPassword,
            initial: _password,
            secret: true,
            validator: (v) => v == _password ? null : l.passwordNotEqual,
            onChanged: (_) {},
          ),
        ];
      case SetupStep.server:
        return [
          AppField(
            label: l.publicAddress,
            initial: _url,
            help: l.publicAddressSetupHint,
            keyboard: TextInputType.url,
            validator: check.url,
            onChanged: (v) => _url = v.trim(),
          ),
          AppChoice(
            label: l.scanInterval,
            value: _interval,
            options: scanIntervals(l, 900),
            onChanged: (v) => _interval = v,
          ),
          AppField(
            label: l.optional(l.anilistToken),
            initial: _anilistToken,
            secret: true,
            help: l.anilistTokenHint,
            onChanged: (v) => _anilistToken = v.trim(),
          ),
          AppField(
            label: l.optional(l.anisearchToken),
            initial: _anisearchToken,
            secret: true,
            help: l.anisearchTokenHint,
            onChanged: (v) => _anisearchToken = v.trim(),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.sendMails),
            subtitle: Text(l.sendMailsHint),
            value: _useMail,
            onChanged: (v) => setState(() => _useMail = v),
          ),
          if (_useMail) MailFields(mail: _mail),
        ];
      case SetupStep.finish:
        return [
          SetupSummary(l.databaseMysql, describe(_mysql)),
          SetupSummary('Redis', describe(_redis)),
          SetupSummary(l.account, '$_name, $_email'),
          SetupSummary(l.publicAddress, _url),
          SetupSummary(l.scanInterval, scanIntervals(l, _interval)[_interval]!),
          SetupSummary(l.anilistToken, _anilistToken.isEmpty ? l.notGiven : l.given),
          SetupSummary(l.anisearchToken, _anisearchToken.isEmpty ? l.notGiven : l.given),
          SetupSummary(l.mail, _useMail ? _mail.host : l.off),
          Note(l.setupNote),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (title, intro) = describeSetupStep(l, _step);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final text = Theme.of(context).textTheme;
    final last = _step == SetupStep.finish;

    final buttons = Wrap(
      alignment: _step.index > 0 ? WrapAlignment.spaceBetween : WrapAlignment.end,
      spacing: 12,
      runSpacing: 8,
      children: [
        if (_step.index > 0)
          TextButton.icon(
            onPressed: _running ? null : () => setState(() => _step = SetupStep.values[_step.index - 1]),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: Text(l.back),
          ),
        FilledButton(
          onPressed: _running ? null : _next,
          child: Text(
            _running
                ? l.settingUp
                : last
                ? l.setupKuebiko
                : l.next,
          ),
        ),
      ],
    );

    final form = Form(
      key: _form,
      child: SingleChildScrollView(
        key: ValueKey(_step),
        padding: EdgeInsets.symmetric(horizontal: wide ? 56 : 20, vertical: wide ? 56 : 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: text.headlineMedium),
              const SizedBox(height: 6),
              Text(intro, style: text.bodyMedium),
              const SizedBox(height: 28),
              FieldColumn(children: _fields()),
              const SizedBox(height: 32),
              if (_running) ...[const LinearProgressIndicator(), const SizedBox(height: 16)],
              buttons,
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  SizedBox(width: 320, child: SetupStepList(current: _step)),
                  Expanded(
                    child: Align(alignment: Alignment.topLeft, child: form),
                  ),
                ],
              )
            : Column(
                children: [
                  SetupStepBar(current: _step),
                  Expanded(child: form),
                ],
              ),
      ),
    );
  }
}
