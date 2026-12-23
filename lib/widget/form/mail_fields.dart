import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show SmtpEncryption;

import '../../data/models/mail_settings.dart';
import '../../l10n.dart';
import 'check.dart';
import 'app_field.dart';
import 'app_choice.dart';
import 'field_column.dart';
import 'field_pair.dart';

/// SMTP, in the setup and in the settings.
class MailFields extends StatelessWidget {
  const MailFields({super.key, required this.mail});

  final MailSettings mail;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final check = Check(l);
    return FieldColumn(
      children: [
        FieldPair(
          flex: const (3, 1),
          AppField(
            label: l.smtpServer,
            initial: mail.host,
            hint: 'mail.example.org',
            validator: check.required,
            onChanged: (v) => mail.host = v.trim(),
          ),
          AppField(
            label: l.port,
            initial: '${mail.port}',
            keyboard: TextInputType.number,
            validator: check.port,
            onChanged: (v) => mail.port = int.tryParse(v) ?? mail.port,
          ),
        ),
        AppChoice(
          label: l.encryption,
          value: mail.encryption,
          options: {
            SmtpEncryption.starttls: 'STARTTLS',
            SmtpEncryption.tls: 'TLS',
            SmtpEncryption.ssl: 'SSL',
            SmtpEncryption.none: l.none,
          },
          onChanged: (v) => mail.encryption = v,
        ),
        FieldPair(
          AppField(label: l.optional(l.user), initial: mail.username, onChanged: (v) => mail.username = v.trim()),
          AppField(
            label: l.optional(l.password),
            initial: mail.password,
            secret: true,
            onChanged: (v) => mail.password = v,
          ),
        ),
        AppField(
          label: l.optional(l.sender),
          initial: mail.from,
          hint: 'kuebiko@example.org',
          validator: check.optionalEmail,
          onChanged: (v) => mail.from = v.trim(),
        ),
      ],
    );
  }
}
