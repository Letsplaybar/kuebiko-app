import 'package:material_ui/material_ui.dart';

import '../../data/app_scope.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../widget/library/sorted_books.dart';
import '../message_page.dart';
import '../../widget/common/page_title.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (query.trim().isEmpty) {
      return MessagePage(title: l.searchTitle, text: l.searchText);
    }
    final books = AppScope.of(context).search(query);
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
