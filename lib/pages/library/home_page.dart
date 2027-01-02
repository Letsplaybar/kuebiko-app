import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/app_state.dart';
import '../../data/models/book_sort.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/form/note.dart';
import '../../widget/library/shelf.dart';
import 'library_page.dart';
import '../message_page.dart';

/// The start page: reading goes on across all libraries, then come the rows of the pinned libraries (#60), as in
/// Plex; pins stay on each device as the user set them.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    state.booksLoadedEvent.subscribe(_update);
    state.listsLoadedEvent.subscribe(_update);
    state.listsFailedEvent.subscribe(_update);
    // series of the books, which group the uploads, and the next volumes
    state.detailsLoadedEvent.subscribe(_update);
    // read, finished or marked: the shelves of reading and what comes next change
    state.positionSavedEvent.subscribe(_update);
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
    state.detailsLoadedEvent.unsubscribe(_update);
    state.positionSavedEvent.unsubscribe(_update);
    state.pinsChangedEvent.unsubscribe(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (state.books.isEmpty) {
      if (state.error != null) return ErrorPanel(error: state.error!, onRetry: state.load);
      // a provider without a server brings the books read on this device only after the lists
      if (state.isLoading || state.restoringReading) return const Center(child: CircularProgressIndicator());
      return MessagePage(
        title: l.emptyTitle,
        text: state.hasLibraries
            ? (state.canUpload && state.libraries.any((library) => library.canUpload) ? l.emptyUploadText : l.emptyText)
            : l.emptySeriesText,
        action: FilledButton(
          onPressed: () => context.go(state.hasLibraries ? '/libraries' : '/library/0/series'),
          child: Text(state.hasLibraries ? l.libraries : l.series),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: state.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 20, bottom: 32),
        children: [
          Shelf(title: l.continueReading, books: state.continueReading()),
          Shelf(title: l.upNext, books: state.nextVolumes()),
          if (state.pinned.isEmpty && state.libraries.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: Dimens.gutter(context), vertical: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Note(l.pinForHome, icon: Icons.push_pin_outlined),
                      TextButton(onPressed: () => context.go('/libraries'), child: Text(l.libraries)),
                    ],
                  ),
                ),
              ),
            ),
          for (final library in state.pinned) ...[
            Shelf.mixed(
              title: l.addedIn(library.name),
              entries: state.recentUploads(library.id),
              link: LibraryPage.allBooks(library.id, BookSort.upload),
            ),
            Shelf(
              title: l.releasedIn(library.name),
              books: state.recentlyReleased(library.id),
              link: LibraryPage.allBooks(library.id, BookSort.published),
            ),
          ],
          Shelf.mixed(title: l.suggestions, entries: state.suggestions()),
          Shelf(title: l.readAgain, books: state.finished()),
        ],
      ),
    );
  }
}
