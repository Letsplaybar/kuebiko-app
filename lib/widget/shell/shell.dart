import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/app_state.dart';
import '../../data/models/library.dart';
import '../../dialogs/upload_dialog.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import 'notification_bell.dart';
import 'side_menu.dart';

/// The frame of all pages: side menu, search, upload and account.
class Shell extends StatelessWidget {
  const Shell({super.key, required this.location, required this.child});

  final Uri location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final compact = Dimens.isCompact(context);
    final menu = SideMenu(path: location.path);
    final page = Column(
      children: [
        _TopBar(location: location, compact: compact),
        Expanded(child: child),
      ],
    );

    return Scaffold(
      drawer: compact ? Drawer(width: Dimens.sidebar + 24, shape: const RoundedRectangleBorder(), child: menu) : null,
      body: SafeArea(
        bottom: false,
        child: compact
            ? page
            : Row(
                children: [
                  SizedBox(width: Dimens.sidebar, child: menu),
                  Expanded(child: page),
                ],
              ),
      ),
    );
  }
}

class _TopBar extends StatefulWidget {
  const _TopBar({required this.location, required this.compact});

  final Uri location;
  final bool compact;

  @override
  State<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<_TopBar> {
  final AppState state = GetIt.instance<AppState>();

  late final _search = TextEditingController(
    text: widget.location.path == '/search' ? widget.location.queryParameters['q'] : null,
  );

  @override
  void didUpdateWidget(_TopBar old) {
    super.didUpdateWidget(old);
    // leaving the search by the menu empties the field
    if (old.location != widget.location && widget.location.path != '/search') _search.clear();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// The library the page belongs to; uploads go there, so there is no "+" elsewhere. Only where the user may
  /// upload (#30).
  Library? _library(AppState state) {
    if (!state.canUpload) return null;
    final library = switch (widget.location.pathSegments) {
      ['library', final id, ...] => state.library(int.tryParse(id) ?? -1),
      ['series', final id] => state.library(state.series(int.tryParse(id))?.libraryId ?? -1),
      _ => null,
    };
    return library != null && library.canUpload ? library : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final name = state.user is Object && state.server != null ? state.user!.name : state.clientName ?? '';
    final scheme = Theme.of(context).colorScheme;
    // what is shown, also when it follows the system
    final dark = Theme.of(context).brightness == Brightness.dark;

    final search = TextField(
      controller: _search,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        hintText: l.searchHint,
        prefixIcon: Icon(Icons.search, size: 20),
        contentPadding: EdgeInsets.symmetric(vertical: 12),
      ),
      onChanged: (text) => context.go(Uri(path: '/search', queryParameters: {'q': text}).toString()),
    );

    final account = MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          onPressed: () => state.setThemeMode(dark ? ThemeMode.light : ThemeMode.dark),
          child: Text(dark ? l.lightDesign : l.darkDesign),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.settings_outlined),
          onPressed: () => context.go('/settings'),
          child: Text(l.settings),
        ),
        if (state.onlyOwnInstance)
          MenuItemButton(
            leadingIcon: const Icon(Icons.logout),
            onPressed: () => state.remove(state.clientName!),
            child: Text(l.logout),
          )
        else
          MenuItemButton(
            leadingIcon: const Icon(Icons.dns_outlined),
            onPressed: () => context.go('/servers'),
            child: Text(l.serverSelection),
          ),
      ],
      builder: (context, menu, _) => IconButton(
        tooltip: l.accountOf(name),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: CircleAvatar(
          radius: 17,
          backgroundColor: scheme.secondaryContainer,
          foregroundColor: scheme.onSecondaryContainer,
          child: Text(
            name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );

    return Container(
      height: Dimens.topBar,
      padding: EdgeInsets.symmetric(horizontal: widget.compact ? 8 : 32),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: KuebikoColors.of(context).hairline)),
      ),
      child: Row(
        children: [
          if (widget.compact)
            IconButton(
              tooltip: l.menu,
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: search),
            ),
          ),
          const SizedBox(width: 12),
          if (_library(state) case final library?)
            IconButton.filled(
              tooltip: l.uploadTo(library.name),
              style: IconButton.styleFrom(
                fixedSize: const Size(44, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.add),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => UploadDialog(library: library),
              ),
            ),
          const SizedBox(width: 8),
          if (state.server != null) NotificationBell(compact: widget.compact),
          account,
        ],
      ),
    );
  }
}
