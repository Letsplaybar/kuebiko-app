import 'package:event/event.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/app_state.dart';
import '../../data/models/library.dart';
import '../../data/models/book_sort.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/library/letter_grid.dart';
import '../../widget/library/library_actions.dart';
import '../../widget/library/library_menu_button.dart';
import '../../widget/library/pin_button.dart';
import '../../widget/library/sorted_books.dart';
import '../../widget/series/series_card.dart';
import '../../widget/library/shelf.dart';
import '../author/author_list.dart';
import '../message_page.dart';
import '../../widget/common/page_title.dart';
import 'terms_view.dart';
import 'library_tab.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({
    super.key,
    required this.library,
    required this.tab,
    this.sort,
    this.descending,
    this.genres = const {},
    this.tags = const {},
    this.unassigned = false,
  });

  /// Chosen genres and tags, from the address (#55).
  final Set<String> genres;
  final Set<String> tags;
  final bool unassigned;

  final Library library;
  final LibraryTab tab;

  /// Sorting of the list of all books, from the address (`/library/1/all?sort=upload&order=asc`).
  final BookSort? sort;
  final bool? descending;

  /// The list of all books of [library], sorted by [sort].
  static String allBooks(int library, [BookSort? sort, bool? descending]) {
    final query = [
      if (sort != null) 'sort=${sort.name}',
      if (descending != null && (sort == null || descending != sort.newestFirst)) 'order=${descending ? 'desc' : 'asc'}',
    ];
    return '/library/$library/all${query.isEmpty ? '' : '?${query.join('&')}'}';
  }

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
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
    // deleted from the menu of a card, which stays on this page
    state.bookDeletedEvent.subscribe(_update);
    state.seriesDeletedEvent.subscribe(_update);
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
    state.bookDeletedEvent.unsubscribe(_update);
    state.seriesDeletedEvent.unsubscribe(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LibraryPage(:library, :tab, :sort, :descending, :genres, :tags, :unassigned) = widget;
    const allBooks = LibraryPage.allBooks;
    final l = context.l10n;
    final header = _Header(library: library, tab: tab);

    switch (tab) {
      case LibraryTab.dashboard:
        return ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            header,
            const SizedBox(height: 12),
            Shelf(title: l.continueReading, books: state.continueReading(library.id)),
            Shelf(title: l.upNext, books: state.nextVolumes(library.id)),
            Shelf.mixed(
              title: l.recentlyAdded,
              entries: state.recentUploads(library.id),
              link: allBooks(library.id, BookSort.upload),
            ),
            Shelf(
              title: l.recentlyReleased,
              books: state.recentlyReleased(library.id),
              link: allBooks(library.id, BookSort.published),
            ),
            Shelf.mixed(title: l.suggestions, entries: state.suggestions(library.id)),
            Shelf(title: l.finished, books: state.finished(library.id)),
            if (state.inLibrary(library.id).isEmpty && !state.isLoading && !state.restoringReading)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: MessagePage(title: l.emptyTitle, text: state.canUpload && library.canUpload ? l.emptyLibraryText : l.emptyText),
              ),
          ],
        );
      case LibraryTab.all:
        return SortedBooks(
          key: ValueKey(library.id),
          header: header,
          books: state.inLibrary(library.id),
          initialSort: sort ?? BookSort.name,
          initialDescending: descending,
          // in the address, so that back and reload keep it
          onSort: (sort, descending) => GoRouter.of(context).replace(allBooks(library.id, sort, descending)),
          letters: true,
          placeKey: 'library.${library.id}.all',
        );
      case LibraryTab.series:
        final series = state.seriesOf(library.id);
        if (series.isEmpty) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: header),
              if (state.error != null)
                SliverToBoxAdapter(child: ErrorPanel(error: state.error!, onRetry: state.load))
              else if (state.isLoading)
                const SliverToBoxAdapter(
                  child: Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator())),
                )
              else
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessagePage(title: l.noSeriesTitle, text: l.noSeriesText),
                ),
            ],
          );
        }
        return LetterGrid(
          key: ValueKey('series ${library.id}'),
          headers: [SliverToBoxAdapter(child: header), const SliverToBoxAdapter(child: SizedBox(height: 20))],
          itemCount: series.length,
          itemBuilder: (_, i) => SeriesCard(series: series[i]),
          letterOf: (i) => letterOf(series[i].name),
          idOf: (i) => '${series[i].id}',
          placeKey: 'library.${library.id}.series',
        );
      case LibraryTab.authors:
        return AuthorList(library: library, header: header);
      case LibraryTab.genres:
        return TermsView(library: library, header: header, genres: genres, tags: tags, none: unassigned);
    }
  }
}

class _Header extends StatefulWidget {
  const _Header({required this.library, required this.tab});

  final Library library;
  final LibraryTab tab;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    // the name changes in place; what a new loading of the lists changes comes with the LibraryPage
    state.libraryUpdatedEvent.subscribe(_libraryUpdated);
  }

  void _libraryUpdated(Value<Library>? args) {
    if (args?.value.id == widget.library.id) setState(() {});
  }

  @override
  void dispose() {
    state.libraryUpdatedEvent.unsubscribe(_libraryUpdated);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _Header(:library, :tab) = widget;
    final l = context.l10n;
    // providers without libraries only have series, local libraries have none
    final tabs = [
      if (library.source != null) ...[LibraryTab.dashboard, LibraryTab.all],
      if (state.hasSeries) LibraryTab.series,
      if (state.hasAuthors(library)) ...[LibraryTab.authors, LibraryTab.genres],
    ];
    String label(LibraryTab t) => switch (t) {
      LibraryTab.dashboard => l.dashboard,
      LibraryTab.all => l.all,
      LibraryTab.series => l.series,
      LibraryTab.authors => l.authors,
      LibraryTab.genres => l.genresAndTags,
    };
    final colors = KuebikoColors.of(context);
    final gutter = Dimens.gutter(context);
    Widget tabButton(LibraryTab t) {
      final selected = t == tab;
      return Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: () => context.go('/library/${library.id}${t.path}'),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            margin: const EdgeInsets.only(right: 28),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: selected ? colors.accentText : Colors.transparent, width: 3)),
            ),
            child: Text(
              label(t),
              style: TextStyle(
                fontSize: 16,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Theme.of(context).colorScheme.onSurface : colors.muted,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: PageTitle(library.name, trailing: library.source == null ? null : PinButton(library: library)),
              ),
              if (Dimens.isCompact(context))
                LibraryMenuButton(library: library)
              else if (state.isAdmin) ...[
                TextButton.icon(
                  onPressed: () => LibraryActions.scan(context, library),
                  icon: const Icon(Icons.radar, size: 20),
                  label: Text(l.scanAgain),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => LibraryActions.renewMetadata(context, library),
                  icon: const Icon(Icons.sync, size: 20),
                  label: Text(l.renewMetadata),
                ),
                LibraryMenuButton(library: library),
              ] else
                LibraryMenuButton(library: library),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.hairline)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [for (final t in tabs) tabButton(t)]),
            ),
          ),
        ],
      ),
    );
  }
}
