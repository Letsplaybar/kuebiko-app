import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/app_state.dart';
import '../../data/models/library.dart';
import '../../dialogs/library_dialog.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../widget/cover/cover.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/library/library_menu_button.dart';
import '../../widget/library/pin_button.dart';
import '../../widget/common/page_title.dart';

class LibrariesPage extends StatefulWidget {
  const LibrariesPage({super.key});

  @override
  State<LibrariesPage> createState() => _LibrariesPageState();
}

class _LibrariesPageState extends State<LibrariesPage> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    state.booksLoadedEvent.subscribe(_update);
    state.listsLoadedEvent.subscribe(_update);
    state.listsFailedEvent.subscribe(_update);
  }

  void _update(_) {
    setState(() {});
  }

  @override
  void dispose() {
    state.booksLoadedEvent.unsubscribe(_update);
    state.listsLoadedEvent.unsubscribe(_update);
    state.listsFailedEvent.unsubscribe(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    return RefreshIndicator(
      onRefresh: state.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(gutter, 28, gutter, 48),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              PageTitle(l.libraries),
              if (state.canCreateLibraries)
                FilledButton.icon(
                  onPressed: () => showDialog<void>(context: context, builder: (_) => const LibraryDialog()),
                  icon: const Icon(Icons.create_new_folder_outlined),
                  label: Text(l.createLibrary),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(l.pinnedHint, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 20),
          if (state.error != null) ErrorPanel(error: state.error!, onRetry: state.load),
          if (state.libraries.isEmpty && state.isLoading) const Center(child: CircularProgressIndicator()),
          if (state.libraries.isEmpty && !state.isLoading && state.error == null) Text(l.noLibraries),
          for (final library in state.libraries) _LibraryRow(library: library),
        ],
      ),
    );
  }
}

class _LibraryRow extends StatelessWidget {
  const _LibraryRow({required this.library});

  final Library library;

  @override
  Widget build(BuildContext context) {
    final state = GetIt.instance<AppState>();
    final l = context.l10n;
    final books = state.recentlyAdded(library.id);
    final series = state.seriesOf(library.id).length;
    final text = Theme.of(context).textTheme;
    final compact = Dimens.isCompact(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go('/library/${library.id}'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                for (final book in books.take(compact ? 2 : 4))
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SizedBox(
                      height: 92,
                      child: Cover(book: book, showState: false, radius: 4),
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(library.name, style: text.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        [
                          l.bookCount(state.inLibrary(library.id).length),
                          if (series > 0) l.seriesCount(series),
                        ].join(', '),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                PinButton(library: library),
                LibraryMenuButton(library: library),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
