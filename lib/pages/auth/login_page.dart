import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show InvalidKeyException, TwoFactorException;

import '../../data/app_scope.dart';
import '../../data/app_state.dart';
import '../../l10n.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/common/feedback.dart';
import '../../widget/common/busy_button.dart';
import '../../services/passkey/passkey.dart';
import 'two_factor_page.dart';
import '../../widget/form/check.dart';
import '../../widget/form/app_field.dart';
import '../../widget/form/field_column.dart';
import 'auth_frame.dart';

/// In the browser the app already comes from its server; the apps ask for it.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  String _server = '';
  String _email = '';
  String _password = '';
  String _name = '';
  String _device = '';
  late bool onlyOwnInstance = false;

  @override
  void initState() {
    final AppState state = GetIt.instance<AppState>();
    onlyOwnInstance = state.onlyOwnInstance;
    super.initState();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    final router = GoRouter.of(context);
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final server = onlyOwnInstance ? Uri.parse(state.origin.origin) : Uri.parse(_server);
    // with a second factor (#20) the server asks for a code; asked again while it is wrong
    String? code;
    var done = false;
    while (true) {
      try {
        await state.login(
          server: server,
          email: _email,
          password: _password,
          name: onlyOwnInstance || _name.isEmpty ? server.host : _name,
          device: _device,
          twoFactorCode: code,
        );
        done = true;
      } on TwoFactorException catch (error) {
        if (!mounted) return;
        if (error.locked) {
          say(context, l.twoFactorLocked);
          return;
        }
        code = await askText(
          context,
          title: l.twoFactor,
          label: l.twoFactorCode,
          text: error.wrong ? l.twoFactorWrong : l.twoFactorAsk,
          // a passkey stands in for the code (#21)
          alternative: PasskeyBrowser.instance.supported ? l.usePasskey : null,
        );
        if (code == askTextAlternative) {
          if (await _passkey(email: _email)) return;
          return;
        }
        if (code == null || code.trim().isEmpty) return;
        continue;
      } catch (error) {
        if (mounted) say(context, error is InvalidKeyException ? l.invalidCredentials : describeError(l, error));
      }
      break;
    }
    if (!done) return;
    messenger.clearSnackBars();
    TextInput.finishAutofillContext();
    router.go('/');
  }

  /// Signs in with a passkey (#21); true when it worked.
  Future<bool> _passkey({String? email}) async {
    final state = AppScope.read(context);
    final router = GoRouter.of(context);
    final l = context.l10n;
    final server = state.web ? Uri.parse(state.origin.origin) : Uri.parse(_server);
    final done = await attempt(
      context,
      () => state.loginWithPasskey(
        server: server,
        email: email == null || email.isEmpty ? null : email,
        name: state.web || _name.isEmpty ? server.host : _name,
        device: _device,
      ),
      describe: (error) => error is InvalidKeyException ? l.passkeyUnknown : describeError(l, error),
    );
    if (done) router.go('/');
    return done;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final check = Check(l);
    return AuthFrame(
      title: l.login,
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: FieldColumn(
              children: [
                if (!onlyOwnInstance) ...[
                  AppField(
                    label: l.serverAddress,
                    hint: 'https://kuebiko.example.org',
                    keyboard: TextInputType.url,
                    validator: check.url,
                    onChanged: (v) => _server = v.trim(),
                  ),
                ],
                AppField(
                  label: l.email,
                  keyboard: TextInputType.emailAddress,
                  autofill: AutofillHints.username,
                  validator: check.email,
                  onChanged: (v) => _email = v.trim(),
                ),
                AppField(
                  label: l.password,
                  secret: true,
                  autofill: AutofillHints.password,
                  validator: check.required,
                  onChanged: (v) => _password = v,
                  onSubmitted: _login,
                ),
                // a browser always reports its own name
                if (!onlyOwnInstance) ...[
                  AppField(
                    label: l.optional(l.clientName),
                    help: l.clientNameHint,
                    validator: (v) => GetIt.instance<AppState>().clients.containsKey(v?.trim()) ? l.nameUsed : null,
                    onChanged: (v) => _name = v.trim(),
                  ),
                  AppField(label: l.optional(l.deviceName), help: l.deviceNameHint, onChanged: (v) => _device = v.trim()),
                ],
                BusyButton(onPressed: _login, label: l.login),
                if (PasskeyBrowser.instance.supported) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _passkey(email: _email),
                    icon: const Icon(Icons.key),
                    label: Text(l.loginWithPasskey),
                  ),
                ],
                TextButton(onPressed: () => context.push('/password-forget'), child: Text(l.forgotPassword)),
                if (!onlyOwnInstance)
                  TextButton(
                    onPressed: () => context.canPop() ? context.pop() : context.go('/servers'),
                    child: Text(l.serverSelection),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
