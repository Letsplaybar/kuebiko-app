part of 'app_state.dart';

/// The bell (#19).
extension AppStateNotifications on AppState {
  /// Loads the list and the number again; quiet when the server is not reachable or has none.
  Future<void> loadNotifications() async {
    final server = this.server;
    if (server == null) return;
    try {
      final list = await server.notifications.list();
      notifications = list.notifications;
      unreadNotifications = list.unread;
      notificationsLoadedEvent.broadcast(Values(
        notifications,
        unreadNotifications
      ));
    } catch (_) {
      // the bell stays as it was
    }
  }

  Future<void> markNotificationRead(api.KuebikoNotification notification) async {
    if (notification.read) return;
    final unread = await server!.notifications.markRead(notification.id);
    notifications = [for (final n in notifications ?? <api.KuebikoNotification>[]) n.id == notification.id ? n.asRead() : n];
    unreadNotifications = unread;
    notificationMarkAsReadEvent.broadcast(Value(notification));
  }

  Future<void> markAllNotificationsRead() async {
    await server!.notifications.markAllRead();
    notifications = [for (final n in notifications ?? <api.KuebikoNotification>[]) n.asRead()];
    unreadNotifications = 0;
    notificationsAllMarkedAsReadEvent.broadcast();
  }

  Future<void> deleteNotification(api.KuebikoNotification notification) async {
    final unread = await server!.notifications.delete(notification.id);
    notifications = [for (final n in notifications ?? <api.KuebikoNotification>[]) if (n.id != notification.id) n];
    unreadNotifications = unread;
    notificationDeletedEvent.broadcast(Value(notification));
  }

  Future<void> deleteAllNotifications() async {
    await server!.notifications.deleteAll();
    notifications = [];
    unreadNotifications = 0;
    notificationsAllDeletedEvent.broadcast();
  }
}
