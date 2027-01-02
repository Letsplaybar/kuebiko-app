import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../data/app_state.dart';
import '../../l10n.dart';
import '../../theme/kuebiko_colors.dart';
import '../series/release_list_utils.dart';

/// The list of notifications with "all read" and "delete all".
class NotificationPanel extends StatefulWidget {
  const NotificationPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<NotificationPanel> createState() => _NotificationPanelState();
}

class _NotificationPanelState extends State<NotificationPanel> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    // the bell loads the list again when it opens the panel; marking and deleting happen here
    state.notificationsLoadedEvent.subscribe(_update);
    state.notificationMarkAsReadEvent.subscribe(_update);
    state.notificationsAllMarkedAsReadEvent.subscribe(_update);
    state.notificationDeletedEvent.subscribe(_update);
    state.notificationsAllDeletedEvent.subscribe(_update);
  }

  @override
  void dispose() {
    state.notificationsLoadedEvent.unsubscribe(_update);
    state.notificationMarkAsReadEvent.unsubscribe(_update);
    state.notificationsAllMarkedAsReadEvent.unsubscribe(_update);
    state.notificationDeletedEvent.unsubscribe(_update);
    state.notificationsAllDeletedEvent.unsubscribe(_update);
    super.dispose();
  }

  void _update(_) {
    if (mounted) setState(() {});
  }

  /// Where an entry leads: the volume if it is one, else the series.
  void _go(BuildContext context, AppState state, api.KuebikoNotification n) {
    // before the panel closes: its context is gone afterwards
    final router = GoRouter.of(context);
    widget.onClose();
    final ebook = n.ebookId;
    if (n.count == 1 && ebook != null && state.book(ebook) != null) {
      router.go('/book/$ebook');
    } else if (n.seriesId != null && state.series(n.seriesId) != null) {
      router.go('/series/${n.seriesId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final list = state.notifications ?? const <api.KuebikoNotification>[];
    final colors = KuebikoColors.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
          child: Text(l.notifications, style: Theme.of(context).textTheme.titleMedium),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
          child: Wrap(
            alignment: WrapAlignment.end,
            children: [
              TextButton(
                onPressed: state.unreadNotifications == 0 ? null : state.markAllNotificationsRead,
                child: Text(l.markAllRead),
              ),
              TextButton(
                onPressed: list.isEmpty ? null : state.deleteAllNotifications,
                child: Text(l.deleteAllNotifications),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: colors.hairline),
        if (list.isEmpty)
          Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(l.noNotifications)))
        else
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final n in list)
                  ListTile(
                    key: ValueKey('notification-${n.id}'),
                    dense: true,
                    leading: Icon(n.read ? Icons.circle_outlined : Icons.circle, size: 10),
                    title: Text(
                      // in shops (#32) or on the server (#19)
                      releaseText(context, n) ??
                          (n.count > 1
                              ? l.newVolumesOf(n.seriesName ?? '', n.count, n.title ?? '')
                              : l.newVolumeOf(n.seriesName ?? '', n.title ?? '')),
                      style: TextStyle(fontWeight: n.read ? FontWeight.w400 : FontWeight.w700),
                    ),
                    trailing: IconButton(
                      tooltip: l.deleteNotification,
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => state.deleteNotification(n),
                    ),
                    onTap: () {
                      state.markNotificationRead(n);
                      _go(context, state, n);
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
