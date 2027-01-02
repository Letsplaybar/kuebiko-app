
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show LibraryAuthor;

import '../../data/app_scope.dart';
import '../../data/app_state.dart';
import '../../data/models/library.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/library/letter_grid.dart';
import '../message_page.dart';
import 'author_page_utils.dart';
import 'author_picture.dart';

/// The authors of a library (#54): alphabetical, with the number of their series and books.
class AuthorList extends StatefulWidget {
  const AuthorList({super.key, required this.library, required this.header});

  final Library library;
  final Widget header;

  @override
  State<AuthorList> createState() => _AuthorListState();
}

class _AuthorListState extends State<AuthorList> {
  final AppState state = GetIt.instance<AppState>();
  @override
  void initState() {
    state.listsLoadedEvent.subscribe(_update);
    super.initState();
  }

  void _update(_) {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    return FutureBuilder<List<LibraryAuthor>>(
      // a new future after loading the lists again, which also brings new books
      future: state.authorsOf(widget.library),
      builder: (context, snapshot) {
        final authors = snapshot.data;
        if (authors == null || authors.isEmpty) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: widget.header),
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
          key: ValueKey('authors ${widget.library.id}'),
          headers: [SliverToBoxAdapter(child: widget.header), const SliverToBoxAdapter(child: SizedBox(height: 12))],
          itemCount: authors.length,
          rowHeight: 68,
          itemBuilder: (context, i) => _AuthorTile(library: widget.library, author: authors[i]),
          // without an author: under #, at the end
          letterOf: (i) => authors[i].name == null ? '#' : letterOf(authors[i].name!),
          idOf: (i) => authors[i].key,
          placeKey: 'library.${widget.library.id}.authors',
        );
      },
    );
  }

  @override
  void dispose() {
    state.listsLoadedEvent.unsubscribe(_update);
    super.dispose();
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
