import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api show BookSuggestion;

import '../../data/app_state.dart';
import '../../data/models/series.dart';
import '../../data/models/book.dart';
import '../../l10n.dart';
import '../../widget/book/book_card.dart';
import '../../widget/cover/cover.dart';
import '../../widget/series/series_card.dart';
import '../../widget/series/section_row.dart';

/// Titles that fit the book (#48): for a volume of a series the similar series of the server, as on the page of the
/// series; for a single volume series and books of the collection with the same genres, author or type.
class BookSuggestions extends StatefulWidget {
  const BookSuggestions({super.key, required this.book, required this.series});

  final Book book;
  final Series? series;

  @override
  State<BookSuggestions> createState() => _SuggestionsState();
}

class _SuggestionsState extends State<BookSuggestions> {
  late final Future<List<Widget>> _cards = _load();
  final AppState state = GetIt.instance<AppState>();

  static const _width = 140.0;

  Future<List<Widget>> _load() async {
    if (state.server == null) return const [];
    if (widget.series case final series?) {
      final found = await series.source.suggestions().catchError((_) => null);
      return [
        for (final s in found?.here ?? const [])
          if (state.series(int.tryParse(s.id)) case final other?)
            SizedBox(width: _width, child: SeriesCard(series: other)),
      ];
    }
    final found = await widget.book.source.suggestions().catchError((_) => <api.BookSuggestion>[]);
    final cards = <Widget>[];
    for (final s in found) {
      // only what this app knows, from the libraries it has loaded
      if (s.isSeries) {
        final other = state.series(s.id);
        if (other != null) cards.add(SizedBox(width: _width, child: SeriesCard(series: other)));
      } else {
        final other = state.book(s.id);
        if (other != null) cards.add(SizedBox(width: _width, child: BookCard(key: ValueKey(other.id), book: other)));
      }
    }
    return cards;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Widget>>(
    future: _cards,
    builder: (context, snapshot) => SectionRow(
      title: context.l10n.youMightLike,
      height: _width / Cover.aspectRatio + BookCard.textHeight(context) + 16,
      children: snapshot.data ?? const [],
    ),
  );
}
