import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_state.dart';
import '../../data/models/library.dart';
import '../../l10n.dart';
import 'library_actions.dart';

/// Three dots with the actions of a library; nothing for users who may not start them.
class LibraryMenuButton extends StatelessWidget {
  const LibraryMenuButton({super.key, required this.library});

  final Library library;

  @override
  Widget build(BuildContext context) {
    final AppState state = GetIt.instance<AppState>();
    final l = context.l10n;
    if (library.source == null || !state.canCreateLibraries) return const SizedBox.shrink();
    return MenuAnchor(
      menuChildren: [
        if (state.isAdmin) ...[
          MenuItemButton(
            leadingIcon: const Icon(Icons.radar),
            onPressed: () => LibraryActions.scan(context, library),
            child: Text(l.scanAgain),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.sync),
            onPressed: () => LibraryActions.renewMetadata(context, library),
            child: Text(l.renewMetadata),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.edit_outlined),
            onPressed: () => LibraryActions.edit(context, library),
            child: Text(l.edit),
          ),
        ],
        MenuItemButton(
          leadingIcon: const Icon(Icons.delete_outline),
          onPressed: () => LibraryActions.remove(context, library),
          child: Text(l.remove),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        tooltip: l.actionsFor(library.name),
        icon: const Icon(Icons.more_vert),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}
