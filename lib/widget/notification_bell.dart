import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../data/app_state.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'release_list.dart';

/// The bell in the top bar (#19): the number of unread notifications, and the list. On a wide screen the list opens
/// under the bell, on a phone as a sheet. Only on a Kuebiko server.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key, required this.compact});

  final bool compact;

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    state.loadNotifications();
    // new volumes come in while the app is open
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => state.loadNotifications());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _open(AppState state) {
    state.loadNotifications();
    if (widget.compact) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheet) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.75),
          child: NotificationPanel(onClose: () => Navigator.of(sheet).pop()),
        ),
      );
    } else {
      showDialog<void>(
        context: context,
        barrierColor: Colors.transparent,
        builder: (dialog) => Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.only(top: Dimens.topBar - 8, right: 32),
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 380, maxHeight: MediaQuery.sizeOf(dialog).height * 0.7),
                child: NotificationPanel(onClose: () => Navigator.of(dialog).pop()),
              ),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final unread = state.unreadNotifications;
    return IconButton(
      tooltip: l.notifications,
      onPressed: () => _open(state),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: Icon(unread > 0 ? Icons.notifications : Icons.notifications_none_outlined),
      ),
    );
  }
}

/// The list of notifications with "all read" and "delete all".
class NotificationPanel extends StatelessWidget {
  const NotificationPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  /// Where an entry leads: the volume if it is one, else the series.
  void _go(BuildContext context, AppState state, api.KuebikoNotification n) {
    // before the panel closes: its context is gone afterwards
    final router = GoRouter.of(context);
    onClose();
    final ebook = n.ebookId;
    if (n.count == 1 && ebook != null && state.book(ebook) != null) {
      router.go('/book/$ebook');
    } else if (n.seriesId != null && state.series(n.seriesId) != null) {
      router.go('/series/${n.seriesId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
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
