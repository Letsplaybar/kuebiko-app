import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../data/app_scope.dart';
import '../../l10n.dart';
import '../../widget/common/feedback.dart';
import '../../widget/common/busy_button.dart';
import '../../widget/form/check.dart';
import '../../widget/form/app_field.dart';
import '../../widget/form/field_column.dart';
import '../../widget/form/note.dart';
import 'auth_frame.dart';

/// The answer does not tell whether the address is known.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  String _server = '';
  String _email = '';
  bool _sent = false;

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    final sent = await attempt(
      context,
      () => state.forgotPassword(state.web ? null : Uri.parse(_server), _email),
    );
    if (sent && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final check = Check(l);
    return AuthFrame(
      title: l.forgotPassword,
      children: [
        if (_sent)
          Note(l.passwordMailSent(_email), icon: Icons.mark_email_read_outlined)
        else
          Form(
            key: _form,
            child: FieldColumn(
              children: [
                if (!state.web)
                  AppField(
                    label: l.serverAddress,
                    hint: 'https://kuebiko.example.org',
                    keyboard: TextInputType.url,
                    validator: check.url,
                    onChanged: (v) => _server = v.trim(),
                  ),
                AppField(
                  label: l.email,
                  keyboard: TextInputType.emailAddress,
                  autofill: AutofillHints.email,
                  validator: check.email,
                  onChanged: (v) => _email = v.trim(),
                ),
                BusyButton(onPressed: _send, label: l.requestPassword),
              ],
            ),
          ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/login'),
          child: Text(l.backToLogin),
        ),
      ],
    );
  }
}
