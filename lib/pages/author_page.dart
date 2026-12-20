import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show LibraryAuthor;

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/book_card.dart';
import '../widget/feedback.dart';
import '../widget/letter_grid.dart';
import '../widget/poster_grid.dart';
import '../widget/series_card.dart';
import '../widget/series_sections.dart';
import 'message_page.dart';

/// The address of an author of a library; books without an author are `~`.
String authorPath(int library, String key) =>
    '/library/$library/authors/${Uri.encodeComponent(key.isEmpty ? '~' : key)}';

/// The initials of a name, for the circle in place of a picture.
String initialsOf(String? name) {
  final parts = (name ?? '').split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.characters.first;
  return parts.length == 1 ? first.toUpperCase() : (first + parts.last.characters.first).toUpperCase();
}

/// The authors of a library (#54): alphabetical, with the number of their series and books.
class AuthorList extends StatelessWidget {
  const AuthorList({super.key, required this.library, required this.header});

  final Library library;
  final Widget header;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    return FutureBuilder<List<LibraryAuthor>>(
      // a new future after loading the lists again, which also brings new books
      future: state.authorsOf(library),
      builder: (context, snapshot) {
        final authors = snapshot.data;
        if (authors == null || authors.isEmpty) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: header),
              if (snapshot.hasError)
                SliverToBoxAdapter(
                  child: ErrorPanel(error: snapshot.error!, onRetry: state.load),
                )
              else if (authors == null)
                const SliverToBoxAdapter(
                  child: Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator())),
                )
              else
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessagePage(title: l.noAuthorsTitle, text: l.noAuthorsText),
                ),
            ],
          );
        }
        return LetterGrid(
          key: ValueKey('authors ${library.id}'),
          headers: [SliverToBoxAdapter(child: header), const SliverToBoxAdapter(child: SizedBox(height: 12))],
          itemCount: authors.length,
          rowHeight: 68,
          itemBuilder: (context, i) => _AuthorTile(library: library, author: authors[i]),
          // without an author: under #, at the end
          letterOf: (i) => authors[i].name == null ? '#' : letterOf(authors[i].name!),
          idOf: (i) => authors[i].key,
          placeKey: 'library.${library.id}.authors',
        );
      },
    );
  }
}

class _AuthorTile extends StatelessWidget {
  const _AuthorTile({required this.library, required this.author});

  final Library library;
  final LibraryAuthor author;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    final colors = KuebikoColors.of(context);
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: gutter),
      leading: AuthorPicture(author: author, size: 40),
      title: Text(author.name ?? l.unknownAuthor, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [if (author.seriesIds.isNotEmpty) l.seriesCount(author.seriesIds.length), l.bookCount(author.bookCount)]
            .join(' · '),
        style: TextStyle(color: colors.muted),
      ),
      onTap: () => context.go(authorPath(library.id, author.key)),
    );
  }
}

/// The picture of an author, if AniList has one, otherwise the initials.
class AuthorPicture extends StatelessWidget {
  const AuthorPicture({super.key, required this.author, required this.size});

  final LibraryAuthor author;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials = CircleAvatar(
      radius: size / 2,
      backgroundColor: scheme.secondaryContainer,
      foregroundColor: scheme.onSecondaryContainer,
      child: author.name == null
          ? Icon(Icons.help_outline, size: size / 2)
          : Text(initialsOf(author.name), style: TextStyle(fontSize: size * .36)),
    );
    if (!author.hasImage) return initials;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: LoadedPicture(owner: author, load: () => author.image(maxWidth: pixels), placeholder: initials),
      ),
    );
  }
}

/// The series and single volumes of one author, like the other grids.
class AuthorPage extends StatelessWidget {
  const AuthorPage({super.key, required this.library, required this.authorKey});

  final Library library;

  /// `~` for books without an author.
  final String authorKey;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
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
                  ],
                ),
              ),
            ),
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
