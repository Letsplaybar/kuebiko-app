import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show LibraryTerm, LibraryTerms;

import '../../data/app_state.dart';
import '../../data/models/library.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../widget/book/book_card.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/library/sliver_poster_grid.dart';
import '../../widget/series/series_card.dart';
import 'terms_page.dart';

/// Genres and tags of a library (#55): chips to choose from, below the series and single volumes that have all
/// chosen ones.
class TermsView extends StatelessWidget {
  const TermsView({
    super.key,
    required this.library,
    required this.header,
    this.genres = const {},
    this.tags = const {},
    this.none = false,
  });

  final Library library;
  final Widget header;

  /// Chosen keys.
  final Set<String> genres;
  final Set<String> tags;

  /// The works with neither genre nor tag.
  final bool none;

  void _choose(BuildContext context, {Set<String>? genres, Set<String>? tags, bool none = false}) =>
      GoRouter.of(context).replace(termsPath(library.id, genres: genres ?? {}, tags: tags ?? {}, none: none));

  @override
  Widget build(BuildContext context) {
    final AppState state = GetIt.instance<AppState>();
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    final text = Theme.of(context).textTheme;
    return FutureBuilder<LibraryTerms>(
      future: state.termsOf(library),
      builder: (context, snapshot) {
        final terms = snapshot.data;
        final slivers = <Widget>[SliverToBoxAdapter(child: header)];
        if (snapshot.hasError) {
          slivers.add(SliverToBoxAdapter(child: ErrorPanel(error: snapshot.error!, onRetry: state.load)));
          return CustomScrollView(slivers: slivers);
        }
        if (terms == null) {
          slivers.add(
            const SliverToBoxAdapter(
              child: Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator())),
            ),
          );
          return CustomScrollView(slivers: slivers);
        }

        Widget chips(String title, List<LibraryTerm> list, Set<String> chosen, bool isGenre) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: text.titleMedium),
            const SizedBox(height: 8),
            if (list.isEmpty) Text(l.noTerms, style: text.bodySmall),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final term in list)
                  FilterChip(
                    label: Text('${term.name} (${term.seriesIds.length + term.bookIds.length})'),
                    selected: chosen.contains(term.key),
                    onSelected: (on) {
                      final next = {...chosen};
                      on ? next.add(term.key) : next.remove(term.key);
                      _choose(
                        context,
                        genres: isGenre ? next : genres,
                        tags: isGenre ? tags : next,
                      );
                    },
                  ),
              ],
            ),
          ],
        );

        // the works that have every chosen genre and tag
        Set<String> worksOf(LibraryTerm term) => {
          for (final id in term.seriesIds) 's$id',
          for (final id in term.bookIds) 'b$id',
        };
        Set<String>? matching;
        if (none) {
          matching = {for (final id in terms.unassignedSeriesIds) 's$id', for (final id in terms.unassignedBookIds) 'b$id'};
        } else {
          for (final term in [
            ...terms.genres.where((t) => genres.contains(t.key)),
            ...terms.tags.where((t) => tags.contains(t.key)),
          ]) {
            final works = worksOf(term);
            matching = matching == null ? works : matching.intersection(works);
          }
          // a chosen key the library does not have matches nothing
          final known = {...terms.genres.map((t) => t.key)}.containsAll(genres) &&
              {...terms.tags.map((t) => t.key)}.containsAll(tags);
          if (!known && (genres.isNotEmpty || tags.isNotEmpty)) matching = {};
        }
        final series = [
          for (final work in matching ?? const <String>{})
            if (work.startsWith('s')) ?state.series(int.parse(work.substring(1))),
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        final books = [
          for (final work in matching ?? const <String>{})
            if (work.startsWith('b')) ?state.book(int.parse(work.substring(1))),
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        final unassigned = terms.unassignedSeriesIds.length + terms.unassignedBookIds.length;

        slivers.add(
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(gutter, 20, gutter, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  chips(l.genres, terms.genres, genres, true),
                  const SizedBox(height: 20),
                  chips(l.tags, terms.tags, tags, false),
                  if (unassigned > 0) ...[
                    const SizedBox(height: 20),
                    FilterChip(
                      avatar: const Icon(Icons.label_off_outlined, size: 18),
                      label: Text('${l.unassigned} ($unassigned)'),
                      selected: none,
                      onSelected: (on) => _choose(context, none: on),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (matching == null)
                    Text(l.chooseTerms, style: text.bodyMedium)
                  else
                    Text(l.titleCount(series.length + books.length), style: text.bodySmall),
                ],
              ),
            ),
          ),
        );
        if (matching != null) {
          slivers.add(
            SliverPosterGrid(
              itemCount: series.length + books.length,
              itemBuilder: (_, i) => i < series.length
                  ? SeriesCard(series: series[i])
                  : BookCard(key: ValueKey(books[i - series.length].id), book: books[i - series.length]),
            ),
          );
        }
        return CustomScrollView(slivers: slivers);
      },
    );
  }
}
