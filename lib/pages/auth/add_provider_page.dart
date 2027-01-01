import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/app_scope.dart';
import '../../data/app_state.dart';
import '../../l10n.dart';
import '../../services/client/client_service.dart';
import '../../vendors/j-novel-club/exceptions/invalid_credentials.dart';
import '../../vendors/j-novel-club/exceptions/missing_credentials.dart';
import '../../vendors/j-novel-club/http_client.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/common/feedback.dart';
import '../../widget/common/busy_button.dart';
import '../../widget/form/check.dart';
import '../../widget/form/app_field.dart';
import '../../widget/form/field_column.dart';
import '../../widget/form/note.dart';
import 'auth_frame.dart';
import 'account_provider.dart';

/// A client besides a Kuebiko server: books on this device or one of the publishers.
class AddProviderPage extends StatefulWidget {
  const AddProviderPage({super.key, required this.provider});

  final AccountProvider provider;

  @override
  State<AddProviderPage> createState() => _AddProviderPageState();
}

class _AddProviderPageState extends State<AddProviderPage> {
  final _form = GlobalKey<FormState>();
  late final AppState _state;
  String _name = '';
  String _email = '';
  String _password = '';

  @override
  void initState() {
    _state = GetIt.instance<AppState>();
    super.initState();
  }

  Future<void> _add() async {
    if (!_form.currentState!.validate()) return;
    final router = GoRouter.of(context);
    final l = context.l10n;
    final done = await attempt(
      context,
      () async {
        switch (widget.provider) {
          case AccountProvider.local:
            await ClientService.service.addLocalClient(_name);
          case AccountProvider.tigerTranslations:
            await ClientService.service.addTigerTranslationsClient(_name);
          case AccountProvider.jNovelClub:
            await JNovelClubHttpClient.login(_email, _password, _name);
        }
        await _state.added(_name);
      },
      describe: (error) =>
          error is InvalidCredentialsException || error is MissingCredentialsException
          ? l.invalidCredentials
          : describeError(l, error),
    );
    if (done) router.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final check = Check(l);
    return AuthFrame(
      title: switch (widget.provider) {
        AccountProvider.local => l.localServer,
        AccountProvider.jNovelClub => 'J-Novel Club',
        AccountProvider.tigerTranslations => 'Tiger Translations',
      },
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: FieldColumn(
              children: [
                if (widget.provider == AccountProvider.local) Note(l.localHint),
                AppField(
                  label: l.name,
                  help: l.clientNameHint,
                  validator: (v) => check.required(v) ?? (_state.clients.containsKey(v!.trim()) ? l.nameUsed : null),
                  onChanged: (v) => _name = v.trim(),
                  onSubmitted: widget.provider == AccountProvider.jNovelClub ? null : _add,
                ),
                if (widget.provider == AccountProvider.jNovelClub) ...[
                  AppField(
                    label: l.email,
                    keyboard: TextInputType.emailAddress,
                    autofill: AutofillHints.email,
                    validator: check.email,
                    onChanged: (v) => _email = v.trim(),
                  ),
                  AppField(
                    label: l.password,
                    secret: true,
                    autofill: AutofillHints.password,
                    validator: check.required,
                    onChanged: (v) => _password = v,
                    onSubmitted: _add,
                  ),
                ],
                BusyButton(onPressed: _add, label: l.createClient),
                TextButton(
                  onPressed: () => context.canPop() ? context.pop() : context.go('/servers'),
                  child: Text(l.back),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
