import 'package:material_ui/material_ui.dart';

import '../../data/app_state.dart';
import '../../data/models/book_sort.dart';
import '../../data/models/book.dart';
import '../../generated/i18n/app_localizations.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../book/book_card.dart';
import 'letter_grid.dart';

String sortLabel(AppLocalizations l, BookSort sort) => switch (sort) {
  BookSort.name => l.sortName,
  BookSort.upload => l.sortAdded,
  BookSort.published => l.sortReleased,
  BookSort.author => l.sortAuthor,
  BookSort.number => l.sortNumber,
};

/// All given books with a choice of the order. Used for "Alle" of a library and for a series.
class SortedBooks extends StatefulWidget {
  const SortedBooks({
    super.key,
    required this.books,
    required this.header,
    this.initialSort = BookSort.name,
    this.initialDescending,
    this.onSort,
    this.footer = const [],
    this.letters = false,
    this.placeKey,
  });

  final List<Book> books;
  final Widget header;
  final BookSort initialSort;

  /// `null`: newest first for dates, otherwise from A.
  final bool? initialDescending;

  /// Called when the user picks another sorting or direction, e.g. to keep it in the address.
  final void Function(BookSort sort, bool descending)? onSort;

  /// The bar of letters at the right edge (#46), when sorted by name or author.
  final bool letters;

  /// Keeps the place in the list under this name (#46).
  final String? placeKey;

  /// Slivers below the books, e.g. the sections of a series page.
  final List<Widget> footer;

  @override
  State<SortedBooks> createState() => _SortedBooksState();
}

class _SortedBooksState extends State<SortedBooks> {
  late BookSort _sort = widget.initialSort;
  late bool _descending = widget.initialDescending ?? widget.initialSort.newestFirst;

  void _sortBy(BookSort sort) {
    setState(() {
      _sort = sort;
      // newest first is what one looks for with dates
      _descending = sort.newestFirst;
    });
    widget.onSort?.call(sort, _descending);
  }

  void _turnAround() {
    setState(() => _descending = !_descending);
    widget.onSort?.call(_sort, _descending);
  }

  @override
  void didUpdateWidget(SortedBooks old) {
    super.didUpdateWidget(old);
    // another link to the same list, e.g. "recently added" after "recently released"
    if (widget.initialSort != old.initialSort && widget.initialSort != _sort) {
      setState(() {
        _sort = widget.initialSort;
        _descending = widget.initialDescending ?? _sort.newestFirst;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final books = AppState.sorted(widget.books, _sort, descending: _descending);
    final gutter = Dimens.gutter(context);
    final l = context.l10n;
    final bar = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        MenuAnchor(
          menuChildren: [
            for (final sort in BookSort.values)
              MenuItemButton(
                leadingIcon: Icon(sort == _sort ? Icons.check : null),
                onPressed: () => _sortBy(sort),
                child: Text(sortLabel(l, sort)),
              ),
          ],
          builder: (context, menu, _) => OutlinedButton.icon(
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            icon: const Icon(Icons.sort, size: 20),
            label: Text(l.sortedBy(sortLabel(l, _sort))),
          ),
        ),
        IconButton(
          tooltip: _descending ? l.descending : l.ascending,
          onPressed: _turnAround,
          icon: Icon(_descending ? Icons.arrow_downward : Icons.arrow_upward),
        ),
        const SizedBox(width: 4),
        Text(l.bookCount(books.length), style: Theme.of(context).textTheme.bodySmall),
      ],
    );

    // the bar follows the field the list is sorted by; dates and numbers have no letters
    final letters = !widget.letters
        ? null
        : switch (_sort) {
            BookSort.name => (int i) => letterOf(books[i].name),
            BookSort.author => (int i) => letterOf(books[i].author),
            _ => null,
          };
    return LetterGrid(
      headers: [
        SliverToBoxAdapter(child: widget.header),
        SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 12), child: bar),
        ),
      ],
      itemCount: books.length,
      itemBuilder: (_, i) => BookCard(key: ValueKey(books[i].id), book: books[i]),
      letterOf: letters,
      idOf: (i) => '${books[i].id}',
      // a place in another order is another place
      placeKey: widget.placeKey == null ? null : '${widget.placeKey}.${_sort.name}.$_descending',
      footer: widget.footer,
    );
  }
}
