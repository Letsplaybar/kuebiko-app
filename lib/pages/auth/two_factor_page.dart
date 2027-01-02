import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;
import 'package:qr_flutter/qr_flutter.dart';

import '../../data/app_state.dart';
import '../../l10n.dart';
import '../../services/passkey/passkey.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/common/feedback.dart';
import '../admin/admin_page.dart';

/// What [askText] returns when its [alternative] button was chosen.
const askTextAlternative = '\u0000alternative';

/// Asks for one line of text, for example the password or a code; null when cancelled, [askTextAlternative] when
/// the [alternative] button was chosen.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  bool secret = false,
  String? text,
  String? alternative,
}) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (text != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(text)),
          TextField(
            controller: controller,
            autofocus: true,
            obscureText: secret,
            decoration: InputDecoration(labelText: label),
            onSubmitted: (value) => Navigator.pop(dialog, value),
          ),
        ],
      ),
      actions: [
        if (alternative != null)
          TextButton(onPressed: () => Navigator.pop(dialog, askTextAlternative), child: Text(alternative)),
        TextButton(onPressed: () => Navigator.pop(dialog), child: Text(dialog.l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(dialog, controller.text), child: Text(dialog.l10n.next)),
      ],
    ),
  );
}

/// The recovery codes, shown only this once, to copy or write down.
Future<void> showRecoveryCodes(BuildContext context, List<String> codes) {
  final l = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l.recoveryCodes),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.recoveryCodesHint),
          const SizedBox(height: 12),
          SelectableText(codes.join('\n'), style: const TextStyle(fontFamily: 'monospace', fontSize: 16)),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: () => Clipboard.setData(ClipboardData(text: codes.join('\n'))),
          icon: const Icon(Icons.copy, size: 18),
          label: Text(l.copy),
        ),
        FilledButton(onPressed: () => Navigator.pop(dialog), child: Text(l.recoveryCodesSaved)),
      ],
    ),
  );
}

/// Two-factor login of the own account (#20): set up with an authenticator app, new recovery codes, switch off.
class TwoFactorPage extends StatefulWidget {
  const TwoFactorPage({super.key});

  @override
  State<TwoFactorPage> createState() => _TwoFactorPageState();
}

class _TwoFactorPageState extends State<TwoFactorPage> {
  late Future<api.TwoFactorStatus> _status = _load();
  api.TotpSetup? _setup;
  late final AppState state;

  api.TwoFactor get _api => state.server!.twoFactor;

  Future<api.TwoFactorStatus> _load() => state.server!.twoFactor.status();

  @override
  void initState() {
    state = GetIt.instance<AppState>();
    super.initState();
  }

  void _reload() {
    final status = _load();
    setState(() {
      _status = status;
    });
  }

  Future<String?> _password() =>
      askText(context, title: context.l10n.confirmWithPassword, label: context.l10n.password, secret: true);

  Future<void> _start() async {
    final password = await _password();
    if (password == null || !mounted) return;
    await attempt(context, () async {
      final setup = await _api.setup(password);
      setState(() => _setup = setup);
    }, describe: (error) => error is api.InvalidKeyException ? context.l10n.wrongPassword : describeError(context.l10n, error));
  }

  Future<void> _confirm(String code) async {
    List<String>? codes;
    final done = await attempt(context, () async => codes = await _api.confirm(code));
    if (!done || !mounted) return;
    setState(() => _setup = null);
    _reload();
    await showRecoveryCodes(context, codes!);
  }

  Future<void> _regenerate() async {
    final password = await _password();
    if (password == null || !mounted) return;
    List<String>? codes;
    final done = await attempt(context, () async => codes = await _api.regenerate(password),
        describe: (error) => error is api.InvalidKeyException ? context.l10n.wrongPassword : describeError(context.l10n, error));
    if (!done || !mounted) return;
    _reload();
    await showRecoveryCodes(context, codes!);
  }

  Future<void> _disable() async {
    final password = await _password();
    if (password == null || !mounted) return;
    final done = await attempt(context, () => _api.disable(password), done: context.l10n.twoFactorOff,
        describe: (error) => error is api.InvalidKeyException ? context.l10n.wrongPassword : describeError(context.l10n, error));
    if (done) _reload();
  }

  late Future<List<api.Passkey>> _passkeys = _loadPasskeys();

  Future<List<api.Passkey>> _loadPasskeys() => state.server!.passkeys.list();

  void _reloadPasskeys() {
    final passkeys = _loadPasskeys();
    final status = _load();
    setState(() {
      _passkeys = passkeys;
      _status = status;
    });
  }

  /// Creates a passkey on this device (#21): password, the browser, a name; the first second factor brings codes.
  Future<void> _addPasskey() async {
    final l = context.l10n;
    final password = await _password();
    if (password == null || !mounted) return;
    final server = state.server!;
    api.PasskeyOptions? options;
    Map? credential;
    final created = await attempt(context, () async {
      options = await server.passkeys.registerOptions(password);
      credential = await PasskeyBrowser.instance.create(options!.publicKey);
    }, describe: (error) => error is api.InvalidKeyException ? l.wrongPassword : describeError(l, error));
    if (!created || !mounted) return;
    final name = await askText(context, title: l.passkeyName, label: l.passkeyName, text: l.passkeyNameHint);
    if (!mounted) return;
    List<String> codes = const [];
    final done = await attempt(
      context,
      () async => codes = await server.passkeys.register(options!, (name ?? '').trim(), credential!),
      done: l.passkeyAdded,
    );
    if (!done || !mounted) return;
    _reloadPasskeys();
    if (codes.isNotEmpty) await showRecoveryCodes(context, codes);
  }

  Future<void> _removePasskey(api.Passkey passkey) async {
    final l = context.l10n;
    final sure = await confirm(context, title: l.passkeyRemove, text: l.passkeyRemoveText(passkey.name), action: l.passkeyRemove);
    if (!sure || !mounted) return;
    final done = await attempt(context, () => state.server!.passkeys.delete(passkey.id));
    if (done) _reloadPasskeys();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final setup = _setup;
    return AdminPage(
      title: l.twoFactor,
      backTo: ('/settings', l.settings),
      children: [
        // passkeys and security keys (#21)
        Text(l.passkeys, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(l.passkeysHint),
        FutureBuilder<List<api.Passkey>>(
          future: _passkeys,
          builder: (context, snapshot) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final passkey in snapshot.data ?? const <api.Passkey>[])
                ListTile(
                  key: ValueKey('passkey-${passkey.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.key),
                  title: Text(passkey.name),
                  subtitle: passkey.lastUsedAt == null ? null : Text(l.passkeyUsed(passkey.lastUsedAt!.toLocal())),
                  trailing: IconButton(
                    tooltip: l.passkeyRemove,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _removePasskey(passkey),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (PasskeyBrowser.instance.supported)
          OutlinedButton.icon(onPressed: _addPasskey, icon: const Icon(Icons.add), label: Text(l.passkeyAdd))
        else
          Text(l.passkeysUnsupported, style: Theme.of(context).textTheme.bodySmall),
        const Divider(height: 40),
        Text(l.authenticatorApp, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        FutureBuilder<api.TwoFactorStatus>(
          future: _status,
          builder: (context, snapshot) {
            final status = snapshot.data;
            if (status == null) return const Center(child: CircularProgressIndicator());
            if (setup != null) return _SetupView(setup: setup, onCode: _confirm);
            if (!status.totp) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.twoFactorOffHint),
                  const SizedBox(height: 16),
                  FilledButton.icon(onPressed: _start, icon: const Icon(Icons.security), label: Text(l.twoFactorSetUp)),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.twoFactorOnHint),
                const SizedBox(height: 8),
                Text(l.recoveryCodesLeft(status.recoveryCodesLeft), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(onPressed: _regenerate, icon: const Icon(Icons.refresh), label: Text(l.newRecoveryCodes)),
                    OutlinedButton.icon(onPressed: _disable, icon: const Icon(Icons.lock_open), label: Text(l.twoFactorDisable)),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The QR code and secret for the app, and the field for its first code.
class _SetupView extends StatefulWidget {
  const _SetupView({required this.setup, required this.onCode});

  final api.TotpSetup setup;
  final Future<void> Function(String code) onCode;

  @override
  State<_SetupView> createState() => _SetupViewState();
}

class _SetupViewState extends State<_SetupView> {
  final _code = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.twoFactorScan),
        const SizedBox(height: 12),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: QrImageView(data: widget.setup.uri, size: 200, backgroundColor: Colors.white),
        ),
        const SizedBox(height: 12),
        Text(l.twoFactorSecret, style: Theme.of(context).textTheme.bodySmall),
        SelectableText(widget.setup.secret, style: const TextStyle(fontFamily: 'monospace', fontSize: 16)),
        const SizedBox(height: 16),
        SizedBox(
          width: 220,
          child: TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l.twoFactorCode),
            onSubmitted: widget.onCode,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => widget.onCode(_code.text), child: Text(l.twoFactorConfirm)),
      ],
    );
  }
}
