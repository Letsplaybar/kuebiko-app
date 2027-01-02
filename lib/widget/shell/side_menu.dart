import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../l10n.dart';
import '../../theme/brand.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import '../../data/app_state.dart';

class SideMenu extends StatefulWidget {
  const SideMenu({super.key, required this.path});

  final String path;

  @override
  State<SideMenu> createState() => _SideMenuState();
}

class _SideMenuState extends State<SideMenu> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    state.booksLoadedEvent.subscribe(_update);
    state.listsLoadedEvent.subscribe(_update);
    state.listsFailedEvent.subscribe(_update);
    state.pinsChangedEvent.subscribe(_update);
  }

  void _update(_) {
    setState(() {});
  }

  @override
  void dispose() {
    state.booksLoadedEvent.unsubscribe(_update);
    state.listsLoadedEvent.unsubscribe(_update);
    state.listsFailedEvent.unsubscribe(_update);
    state.pinsChangedEvent.unsubscribe(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.path;
    final l = context.l10n;
    final colors = KuebikoColors.of(context);
    Widget entry(IconData icon, String label, String target) =>
        _Entry(icon: icon, label: label, target: target, selected: path == target);

    return Material(
      color: colors.sidebar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 22),
            child: Text(
              'Kuebiko',
              style: TextStyle(
                fontFamily: 'Roboto Condensed',
                fontWeight: FontWeight.w700,
                fontSize: 26,
                color: colors.sidebarText,
              ),
            ),
          ),
          if (!state.web)
            _Entry(
              icon: Icons.dns_outlined,
              label: state.clientName ?? l.serverSelection,
              target: '/servers',
              selected: path.startsWith('/servers'),
            ),
          entry(Icons.home_outlined, l.home, '/'),
          if (state.hasLibraries) entry(Icons.local_library_outlined, l.libraries, '/libraries'),
          if (state.server != null && state.hasSeries) entry(Icons.bookmarks_outlined, l.followedSeries, '/following'),
          if (!state.hasLibraries && state.hasSeries) entry(Icons.auto_stories_outlined, l.series, '/library/0/series'),
          if (state.hasLibraries) _Heading(l.pinned),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            proxyDecorator: (child, _, _) =>
                Material(color: Brand.shadow, elevation: 8, borderRadius: BorderRadius.circular(8), child: child),
            onReorderItem: (from, to) => state.movePinned(state.pinned[from], to),
            children: [
              for (final (index, library) in state.pinned.indexed)
                _Entry(
                  key: ValueKey(library.id),
                  icon: Icons.collections_bookmark_outlined,
                  label: library.name,
                  target: '/library/${library.id}',
                  selected: path == '/library/${library.id}' || path.startsWith('/library/${library.id}/'),
                  dragIndex: index,
                  onUnpin: () => state.togglePin(library),
                ),
            ],
          ),
          if (state.hasLibraries && state.pinned.isEmpty && !state.isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                l.pinHint,
                style: TextStyle(color: colors.sidebarText.withValues(alpha: .75), fontSize: 13, height: 1.35),
              ),
            ),
          _Heading(l.management),
          if (state.server != null || state.uploads.isNotEmpty) entry(Icons.task_alt, l.tasks, '/tasks'),
          if (state.isAdmin) entry(Icons.group_outlined, l.users, '/users'),
          _Entry(
            icon: Icons.settings_outlined,
            label: l.settings,
            target: '/settings',
            selected: path.startsWith('/settings'),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 22, 12, 6),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: KuebikoColors.of(context).sidebarText.withValues(alpha: .7),
      ),
    ),
  );
}

class _Entry extends StatefulWidget {
  const _Entry({
    super.key,
    required this.icon,
    required this.label,
    required this.target,
    required this.selected,
    this.dragIndex,
    this.onUnpin,
  });

  final IconData icon;
  final String label;
  final String target;
  final bool selected;

  /// Position among the pinned libraries, which can be moved.
  final int? dragIndex;
  final VoidCallback? onUnpin;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = KuebikoColors.of(context);
    final compact = Dimens.isCompact(context);
    final dragIndex = widget.dragIndex;
    final row = Row(
      children: [
        const SizedBox(width: 12),
        // pointing at a pinned library turns its icon into a handle
        if (dragIndex != null && _hovered && !compact)
          ReorderableDragStartListener(
            index: dragIndex,
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: Tooltip(
                message: context.l10n.dragToMove,
                child: const Icon(Icons.drag_indicator, size: 21, color: Brand.shadow2),
              ),
            ),
          )
        else
          Icon(widget.icon, size: 21, color: widget.selected ? colors.sidebarText : Brand.shadow2),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.sidebarText,
              fontSize: 15,
              fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        if (widget.onUnpin != null)
          Opacity(
            opacity: _hovered || compact ? 1 : 0,
            child: IconButton(
              tooltip: context.l10n.unpinNamed(widget.label),
              iconSize: 17,
              color: Brand.shadow2,
              icon: const Icon(Icons.push_pin),
              onPressed: widget.onUnpin,
            ),
          ),
      ],
    );

    final entry = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: widget.selected ? colors.sidebarActive : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            hoverColor: Brand.shadow2.withValues(alpha: .14),
            focusColor: Brand.shadow2.withValues(alpha: .28),
            onTap: () {
              Scaffold.maybeOf(context)?.closeDrawer();
              context.go(widget.target);
            },
            child: SizedBox(height: 44, child: row),
          ),
        ),
      ),
    );
    // with a finger: hold, then move
    return dragIndex != null && compact ? ReorderableDelayedDragStartListener(index: dragIndex, child: entry) : entry;
  }
}
