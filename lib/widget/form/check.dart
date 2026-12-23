import 'package:material_ui/material_ui.dart';

import '../../generated/i18n/app_localizations.dart';
import '../../l10n.dart';

/// The checks of the server, so that mistakes show up before sending.
class Check {
  const Check(this.l);

  Check.of(BuildContext context) : l = context.l10n;

  final AppLocalizations l;

  String? required(String? value) => value == null || value.trim().isEmpty ? l.fieldRequired : null;

  String? email(String? value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value?.trim() ?? '') ? null : l.emailInvalid;

  String? optionalEmail(String? value) => value == null || value.trim().isEmpty ? null : email(value);

  String? password(String? value) {
    final text = value ?? '';
    final good =
        text.length >= 8 &&
        text.contains(RegExp(r'\p{Ll}', unicode: true)) &&
        text.contains(RegExp(r'\p{Lu}', unicode: true)) &&
        text.contains(RegExp(r'\d')) &&
        text.contains(RegExp(r'[^\p{L}\p{N}\s]', unicode: true));
    return good ? null : l.passwordRules;
  }

  String? newPassword(String? value) => value == null || value.isEmpty ? null : password(value);

  String? port(String? value) {
    final port = int.tryParse(value ?? '');
    return port != null && port > 0 && port < 65536 ? null : l.portInvalid;
  }

  String? url(String? value) {
    final uri = Uri.tryParse(value?.trim() ?? '');
    return uri != null && uri.host.isNotEmpty && (uri.scheme == 'http' || uri.scheme == 'https') ? null : l.urlInvalid;
  }
}
