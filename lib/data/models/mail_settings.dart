import 'package:kuebiko_client/kuebiko_client.dart' as api;

class MailSettings {
  MailSettings({
    this.host = '',
    this.port = 587,
    this.username = '',
    this.password = '',
    this.encryption = api.SmtpEncryption.starttls,
    this.from = '',
  });

  factory MailSettings.of(api.SmtpConfig config) => MailSettings(
    host: config.hostName,
    port: config.port,
    username: config.username,
    password: config.password ?? '',
    encryption: config.encryptionType,
    from: config.fromAddress ?? '',
  );

  String host;
  int port;
  String username;
  String password;
  api.SmtpEncryption encryption;
  String from;

  api.SmtpConfig toConfig() => api.SmtpConfig(
    host: Uri.parse(host),
    port: port,
    username: username,
    password: password,
    encryption: encryption.value,
    fromAddress: from.isEmpty ? null : from,
  );
}
