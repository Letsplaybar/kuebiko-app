import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show AuthorWork, LibraryAuthor;

import '../../data/app_state.dart';
import '../../data/models/library.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../widget/book/book_card.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/library/sliver_poster_grid.dart';
import '../../widget/series/series_card.dart';
import '../message_page.dart';
import '../../widget/common/page_title.dart';
import 'author_page_utils.dart';
import 'author_picture.dart';
import 'work_tile.dart';

/// The series and single volumes of one author, like the other grids.
class AuthorPage extends StatefulWidget {
  const AuthorPage({super.key, required this.library, required this.authorKey, this.elsewhere = false});

  final Library library;

  /// The works that are not on the server (#67) instead of those that are.
  final bool elsewhere;

  /// `~` for books without an author.
  final String authorKey;

  @override
  State<AuthorPage> createState() => _AuthorPageState();
}

class _AuthorPageState extends State<AuthorPage> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    // the router builds this page once; a new loading of the lists brings new authors, series and books
    state.booksLoadedEvent.subscribe(_update);
    state.listsLoadedEvent.subscribe(_update);
    // deleted from the menu of a card, which stays on this page
    state.bookDeletedEvent.subscribe(_update);
    state.seriesDeletedEvent.subscribe(_update);
  }

  @override
  void dispose() {
    state.booksLoadedEvent.unsubscribe(_update);
    state.listsLoadedEvent.unsubscribe(_update);
    state.bookDeletedEvent.unsubscribe(_update);
    state.seriesDeletedEvent.unsubscribe(_update);
    super.dispose();
  }

  void _update(_) {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final AuthorPage(:library, :authorKey, :elsewhere) = widget;
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    final key = authorKey == '~' ? '' : authorKey;
    return FutureBuilder<List<LibraryAuthor>>(
      future: state.authorsOf(library),
      builder: (context, snapshot) {
        if (snapshot.hasError) return ErrorPanel(error: snapshot.error!, onRetry: state.load);
        final authors = snapshot.data;
        if (authors == null) return const Center(child: CircularProgressIndicator());
        final author = authors.where((a) => a.key == key).firstOrNull;
        if (author == null) return MessagePage.notFound(context);
        final series = [for (final id in author.seriesIds) ?state.series(id)];
        final books = [for (final id in author.bookIds) ?state.book(id)];
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextButton.icon(
                      onPressed: () => context.go('/library/${library.id}/authors'),
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: Text(l.authorsOf(library.name)),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        AuthorPicture(author: author, size: 64),
                        const SizedBox(width: 16),
                        Flexible(child: PageTitle(author.name ?? l.unknownAuthor)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [if (series.isNotEmpty) l.seriesCount(series.length), l.bookCount(author.bookCount)].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    // the works of an author: here, and elsewhere as AniList knows them (#67)
                    if (author.name != null && state.hasAuthors(library)) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text(l.onThisServer),
                            selected: !elsewhere,
                            onSelected: (_) => context.go(authorPath(library.id, key)),
                          ),
                          ChoiceChip(
                            label: Text(l.moreSeries),
                            selected: elsewhere,
                            onSelected: (_) => context.go(authorPath(library.id, key, elsewhere: true)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (elsewhere)
              SliverToBoxAdapter(child: _Elsewhere(library: library, authorKey: key))
            else
              SliverPosterGrid(
                itemCount: series.length + books.length,
                itemBuilder: (_, i) => i < series.length
                    ? SeriesCard(series: series[i])
                    : BookCard(key: ValueKey(books[i - series.length].id), book: books[i - series.length]),
              ),
          ],
        );
      },
    );
  }
}

/// What the author made besides the series on the server, from AniList (#67); a tap opens it there.
class _Elsewhere extends StatelessWidget {
  const _Elsewhere({required this.library, required this.authorKey});

  final Library library;
  final String authorKey;

  @override
  Widget build(BuildContext context) {
    final AppState state = GetIt.instance<AppState>();
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 48),
      child: FutureBuilder<List<AuthorWork>>(
        future: state.authorWorksOf(library, authorKey),
        builder: (context, snapshot) {
          if (snapshot.hasError) return ErrorPanel(error: snapshot.error!, onRetry: state.load);
          final works = snapshot.data;
          if (works == null) return const Center(child: CircularProgressIndicator());
          if (works.isEmpty) return Text(l.noMoreSeries, style: Theme.of(context).textTheme.bodyMedium);
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [for (final work in works) WorkTile(work: work)],
          );
        },
      ),
    );
  }
}
