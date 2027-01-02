import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show NotificationPreferences;

import '../../l10n.dart';
import '../../widget/account/anilist_link_tile.dart';
import '../../widget/account/anisearch_link_tile.dart';
import '../../widget/account/mangabaka_link_tile.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/common/feedback.dart';
import '../admin/admin_page.dart';
import '../../data/app_state.dart';

/// Own settings on top, those of the server below for admins.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    // also switched in the top bar; from "system" to the same brightness the theme itself stays the same
    state.themeModeChangedEvent.subscribe(_update);
  }

  @override
  void dispose() {
    state.themeModeChangedEvent.unsubscribe(_update);
    super.dispose();
  }

  void _update(_) {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;

    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 6),
      child: Text(label, style: Theme.of(context).textTheme.titleLarge),
    );
    Widget link(IconData icon, String title, String subtitle, VoidCallback onTap) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );

    return AdminPage(
      title: l.settings,
      children: [
        heading(l.appearance),
        const SizedBox(height: 6),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode_outlined), label: Text(l.light)),
            ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode_outlined), label: Text(l.dark)),
            ButtonSegment(
              value: ThemeMode.system,
              icon: const Icon(Icons.brightness_auto_outlined),
              label: Text(l.systemTheme),
            ),
          ],
          selected: {state.themeMode},
          onSelectionChanged: (mode) => state.setThemeMode(mode.first),
        ),
        const SizedBox(height: 10),
        link(Icons.menu_book_outlined, l.reader, l.readerHint, () => context.push('/settings/reader')),
        if (state.server != null) ...[
          heading(l.account),
          link(
            Icons.person_outline,
            l.profile,
            state.user?.email ?? '',
            () => context.push('/settings/profile'),
          ),
          link(Icons.devices_outlined, l.devices, l.devicesHint, () => context.push('/settings/devices')),
          link(Icons.security, l.twoFactor, l.twoFactorHint, () => context.push('/settings/two-factor')),
          const AnilistLinkTile(),
          const AnisearchLinkTile(),
          const MangabakaLinkTile(),
          const _FollowOnRead(),
          const _EmailNotifications(),
          const _Announcements(),
        ],
        if (state.isAdmin) ...[
          heading(l.serverSettings),
          link(Icons.tune, l.general, l.generalHint, () => context.push('/settings/general')),
          link(Icons.auto_awesome_outlined, l.metadata, l.metadataHint, () => context.push('/settings/metadata')),
          link(Icons.mail_outline, l.mail, l.mailHint, () => context.push('/settings/mail')),
          link(Icons.storage_outlined, l.connections, l.connectionsHint, () => context.push('/settings/connections')),
        ],
        heading(l.about),
        link(Icons.description_outlined, l.licenses, l.licensesHint, () => showLicensePage(context: context)),
      ],
    );
  }
}

/// Whether starting to read a volume follows its series (#31); on unless switched off.
class _FollowOnRead extends StatefulWidget {
  const _FollowOnRead();

  @override
  State<_FollowOnRead> createState() => _FollowOnReadState();
}

class _FollowOnReadState extends State<_FollowOnRead> {
  bool? _on;
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    state.server?.follows.followOnRead().then((on) {
      if (mounted) setState(() => _on = on);
    }).catchError((_) {});
  }

  Future<void> _set(bool on) async {
    final before = _on;
    setState(() => _on = on);
    try {
      await state.server!.follows.setFollowOnRead(on);
    } catch (error) {
      if (!mounted) return;
      setState(() => _on = before);
      say(context, describeError(context.l10n, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.bookmark_add_outlined),
      title: Text(l.followOnRead),
      subtitle: Text(l.followOnReadHint),
      value: _on ?? true,
      onChanged: _on == null ? null : _set,
    );
  }
}

/// Whether notifications also come by e-mail, summed up (#19); off unless switched on. Greyed out while the server
/// cannot send mail.
class _EmailNotifications extends StatefulWidget {
  const _EmailNotifications();

  @override
  State<_EmailNotifications> createState() => _EmailNotificationsState();
}

class _EmailNotificationsState extends State<_EmailNotifications> {
  NotificationPreferences? _preferences;
  final AppState state = GetIt.instance<AppState>();
  bool? _on;

  @override
  void initState() {
    super.initState();
    state.server?.notifications.preferences().then((preferences) {
      if (mounted) {
        setState(() {
          _preferences = preferences;
          _on = preferences.email;
        });
      }
    }).catchError((_) {});
  }

  Future<void> _set(bool on) async {
    final before = _on;
    setState(() => _on = on);
    try {
      await state.server!.notifications.setEmail(on);
    } catch (error) {
      if (!mounted) return;
      setState(() => _on = before);
      say(context, describeError(context.l10n, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final available = _preferences?.mailAvailable ?? false;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.mail_outline),
      title: Text(l.emailNotifications),
      subtitle: Text(available || _preferences == null ? l.emailNotificationsHint : l.emailNotificationsNoMail),
      value: _on ?? false,
      onChanged: _preferences == null || !available ? null : _set,
    );
  }
}

/// Whether volumes that are announced but not out yet are told (#32); off unless switched on.
class _Announcements extends StatefulWidget {
  const _Announcements();

  @override
  State<_Announcements> createState() => _AnnouncementsState();
}

class _AnnouncementsState extends State<_Announcements> {
  bool? _on;
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    state.server?.notifications.preferences().then((preferences) {
      if (mounted) setState(() => _on = preferences.announcements);
    }).catchError((_) {});
  }

  Future<void> _set(bool on) async {
    final before = _on;
    setState(() => _on = on);
    try {
      await state.server!.notifications.setAnnouncements(on);
    } catch (error) {
      if (!mounted) return;
      setState(() => _on = before);
      say(context, describeError(context.l10n, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.event_outlined),
      title: Text(l.announcements),
      subtitle: Text(l.announcementsHint),
      value: _on ?? false,
      onChanged: _on == null ? null : _set,
    );
  }
}
