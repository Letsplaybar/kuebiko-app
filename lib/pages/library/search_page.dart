import 'package:event/event.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_state.dart';
import '../../data/models/book.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../widget/library/sorted_books.dart';
import '../message_page.dart';
import '../../widget/common/page_title.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.query});

  final String query;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final AppState state = GetIt.instance<AppState>();

  /// What the last build found.
  List<Book> _found = const [];

  @override
  void initState() {
    super.initState();
    // the router builds a new page for a new query; these change what the same query finds
    state.booksLoadedEvent.subscribe(_update);
    state.listsLoadedEvent.subscribe(_update);
    state.bookDeletedEvent.subscribe(_update);
    state.bookMetadataSavedEvent.subscribe(_update);
    state.bookDataFetchedEvent.subscribe(_detailsLoaded);
  }

  @override
  void dispose() {
    state.booksLoadedEvent.unsubscribe(_update);
    state.listsLoadedEvent.unsubscribe(_update);
    state.bookDeletedEvent.unsubscribe(_update);
    state.bookMetadataSavedEvent.unsubscribe(_update);
    state.bookDataFetchedEvent.unsubscribe(_detailsLoaded);
    super.dispose();
  }

  void _update(_) {
    setState(() {});
  }

  /// The author comes with the details; many arrive in a row, so only a new match builds the page again.
  void _detailsLoaded(Value<Book>? args) {
    final book = args?.value;
    final needle = widget.query.trim().toLowerCase();
    if (book == null || needle.isEmpty || _found.contains(book)) return;
    if (book.author.toLowerCase().contains(needle)) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final query = widget.query;
    if (query.trim().isEmpty) {
      _found = const [];
      return MessagePage(title: l.searchTitle, text: l.searchText);
    }
    final books = _found = state.search(query);
    if (books.isEmpty) {
      return MessagePage(title: l.nothingFound, text: l.nothingFoundText(query));
    }
    final gutter = Dimens.gutter(context);
    return SortedBooks(
      books: books,
      header: Padding(padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 0), child: PageTitle(l.searchFor(query))),
    );
  }
}
