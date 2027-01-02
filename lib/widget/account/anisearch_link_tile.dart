import 'dart:async';

import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show AnisearchLink;
import 'package:url_launcher/url_launcher.dart';

import '../../data/app_state.dart';
import '../../l10n.dart';
import '../common/error_panel.dart';
import '../common/feedback.dart';

/// Links the aniSearch account of the user (#35), like the AniList tile: the browser opens aniSearch, the server gets
/// the tokens when the user allows it, and this tile asks now and then until the link is there. aniSearch lets a user
/// start three links in five minutes; the server says so with a 429, shown here in words.
class AnisearchLinkTile extends StatefulWidget {
  const AnisearchLinkTile({super.key});

  @override
  State<AnisearchLinkTile> createState() => _AnisearchLinkTileState();
}

class _AnisearchLinkTileState extends State<AnisearchLinkTile> {
  AnisearchLink? _link;
  Timer? _poll;
  bool _waiting = false;
  late final AppState state;

  static const _every = Duration(seconds: 3);
  static const _giveUp = Duration(minutes: 10);

  @override
  void initState() {
    state = GetIt.instance<AppState>();
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final link = await state.server!.accountLinks.anisearch();
      if (mounted) setState(() => _link = link);
    } catch (_) {
      // hidden without an answer, like on servers that have no links
    }
  }

  Future<void> _connect() async {
    final server = state.server!;
    final uri = await _try(() => server.accountLinks.connectAnisearch());
    if (uri == null || !mounted) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    setState(() => _waiting = true);
    final started = DateTime.now();
    _poll?.cancel();
    _poll = Timer.periodic(_every, (timer) async {
      if (!mounted || DateTime.now().difference(started) > _giveUp) {
        timer.cancel();
        if (mounted) setState(() => _waiting = false);
        return;
      }
      try {
        final link = await server.accountLinks.anisearch();
        if (!mounted) return;
        if (link.connected && !link.expired) {
          timer.cancel();
          setState(() {
            _link = link;
            _waiting = false;
          });
        }
      } catch (_) {
        // asked again next time
      }
    });
  }

  Future<void> _disconnect() async {
    final server = state.server!;
    final link = await _try(() => server.accountLinks.disconnectAnisearch());
    if (link != null && mounted) setState(() => _link = link);
  }

  Future<void> _setSync({bool? to, bool? from}) async {
    final server = state.server!;
    final link = await _try(() => server.accountLinks.setAnisearchSync(to: to, from: from));
    if (link != null && mounted) setState(() => _link = link);
  }

  Future<T?> _try<T>(Future<T> Function() action) async {
    T? result;
    await attempt(
      context,
      () async => result = await action(),
      describe: (error) => error is DioException && error.response?.statusCode == 429
          ? context.l10n.anisearchTooManyLinks
          : describeError(context.l10n, error),
    );
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final link = _link;
    if (link == null) return const SizedBox.shrink();
    final l = context.l10n;
    final String subtitle;
    if (!link.configured && !link.connected) {
      subtitle = l.anisearchNotSetUp;
    } else if (_waiting) {
      subtitle = l.anisearchWaiting;
    } else if (link.connected && link.expired) {
      subtitle = l.anisearchExpired(link.name ?? '');
    } else if (link.connected) {
      subtitle = l.anisearchLinked(link.name ?? '');
    } else {
      subtitle = l.anisearchLinkHint;
    }
    final tile = ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.link),
      title: Text(l.anisearchAccount),
      subtitle: Text(subtitle),
      trailing: _waiting
          ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
          : link.connected
              ? Wrap(
                  spacing: 8,
                  children: [
                    if (link.expired) FilledButton(onPressed: _connect, child: Text(l.anilistLinkAgain)),
                    OutlinedButton(onPressed: _disconnect, child: Text(l.anilistUnlink)),
                  ],
                )
              : FilledButton(onPressed: link.configured ? _connect : null, child: Text(l.anilistLink)),
    );
    if (!link.connected) return tile;
    // reading progress both ways (#36): what waits to be sent or was given up, and how the last read of aniSearch went
    final String sendHint;
    if (!link.syncTo) {
      sendHint = l.anisearchSendOff;
    } else if (link.failed > 0) {
      sendHint = l.anisearchSyncFailed(link.failed);
    } else if (link.pending > 0) {
      sendHint = l.anisearchSyncPending(link.pending);
    } else {
      sendHint = l.anisearchSendHint;
    }
    final takeHint = !link.syncFrom
        ? l.anisearchTakeOff
        : link.lastSyncResult == null
            ? l.anisearchTakeHint
            : l.anisearchTakeResult(link.lastSyncResult!);
    return Column(
      children: [
        tile,
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.upload_outlined),
          title: Text(l.anisearchSend),
          subtitle: Text(sendHint),
          value: link.syncTo,
          onChanged: link.expired ? null : (on) => _setSync(to: on),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.download_outlined),
          title: Text(l.anisearchTake),
          subtitle: Text(takeHint),
          value: link.syncFrom,
          onChanged: link.expired ? null : (on) => _setSync(from: on),
        ),
      ],
    );
  }
}
