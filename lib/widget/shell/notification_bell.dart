import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_state.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import 'notification_panel.dart';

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
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    state.loadNotifications();
    // new volumes come in while the app is open
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => state.loadNotifications());
    // every one of them changes the number
    state.notificationsLoadedEvent.subscribe(_update);
    state.notificationMarkAsReadEvent.subscribe(_update);
    state.notificationsAllMarkedAsReadEvent.subscribe(_update);
    state.notificationDeletedEvent.subscribe(_update);
    state.notificationsAllDeletedEvent.subscribe(_update);
  }

  @override
  void dispose() {
    _timer?.cancel();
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

  void _open() {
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
    final l = context.l10n;
    final unread = state.unreadNotifications;
    return IconButton(
      tooltip: l.notifications,
      onPressed: () => _open(),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: Icon(unread > 0 ? Icons.notifications : Icons.notifications_none_outlined),
      ),
    );
  }
}
