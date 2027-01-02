import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show AnilistLink;
import 'package:url_launcher/url_launcher.dart';

import '../../data/app_state.dart';
import '../../l10n.dart';
import '../common/feedback.dart';

/// Links the AniList account of the user without copying a token (#17): the browser opens AniList, the server gets
/// the token when the user allows it, and this tile asks now and then until the link is there.
class AnilistLinkTile extends StatefulWidget {
  const AnilistLinkTile({super.key});

  @override
  State<AnilistLinkTile> createState() => _AnilistLinkTileState();
}

class _AnilistLinkTileState extends State<AnilistLinkTile> {
  AnilistLink? _link;
  Timer? _poll;
  bool _waiting = false;
  late final AppState state;

  /// How often the server is asked while the user allows Kuebiko at AniList, and for how long (the server keeps the
  /// started link for ten minutes).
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
      final link = await state.server!.accountLinks.anilist();
      if (mounted) setState(() => _link = link);
    } catch (_) {
      // the tile stays hidden without an answer, like on servers that have no links
    }
  }

  Future<void> _connect() async {
    final server = state.server!;
    final uri = await _try(() => server.accountLinks.connectAnilist());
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
        final link = await server.accountLinks.anilist();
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
    final link = await _try(() => server.accountLinks.disconnectAnilist());
    if (link != null && mounted) setState(() => _link = link);
  }

  Future<void> _setSync(bool on) async {
    final server = state.server!;
    final link = await _try(() => server.accountLinks.setAnilistSync(on));
    if (link != null && mounted) setState(() => _link = link);
  }

  Future<T?> _try<T>(Future<T> Function() action) async {
    T? result;
    await attempt(context, () async => result = await action());
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final link = _link;
    if (link == null) return const SizedBox.shrink();
    final l = context.l10n;
    final String subtitle;
    if (!link.configured && !link.connected) {
      subtitle = l.anilistNotSetUp;
    } else if (_waiting) {
      subtitle = l.anilistWaiting;
    } else if (link.connected && link.expired) {
      subtitle = l.anilistExpired(link.name ?? '');
    } else if (link.connected) {
      subtitle = l.anilistLinked(link.name ?? '');
    } else {
      subtitle = l.anilistLinkHint;
    }
    final tile = ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.link),
      title: Text(l.anilistAccount),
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
    // reading progress (#18): sent in the background; what waits or was given up is said below
    final String sync;
    if (!link.sync) {
      sync = l.anilistSyncOff;
    } else if (link.failed > 0) {
      sync = l.anilistSyncFailed(link.failed);
    } else if (link.pending > 0) {
      sync = l.anilistSyncPending(link.pending);
    } else {
      sync = l.anilistSyncHint;
    }
    return Column(
      children: [
        tile,
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.sync),
          title: Text(l.anilistSync),
          subtitle: Text(sync),
          value: link.sync,
          onChanged: link.expired ? null : _setSync,
        ),
      ],
    );
  }
}
