import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/app_scope.dart';
import '../../data/models/book.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../services/ebook/parted_book.dart';
import '../../widget/cover/cover_image.dart';
import '../../widget/library/shelf.dart';
import '../../data/app_state.dart';
import 'book_series_tile.dart';
import 'book_info.dart';
import 'book_parts.dart';
import 'reading_cover.dart';
import 'book_suggestions.dart';

/// One book in front of its blurred cover: read, download, convert or edit it.
class BookPage extends StatefulWidget {
  const BookPage({super.key, required this.book});

  final Book book;

  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  Book get book => widget.book;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final state = AppScope.read(context);
    try {
      await state.loadDetails(book, again: book.hasDetails);
      if (state.series(book.seriesId) case final series?) await state.loadBooksOf(series);
    } catch (_) {
      // the page shows what is known
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final surface = Theme.of(context).colorScheme.surface;
    final gutter = Dimens.gutter(context);
    final series = state.series(book.seriesId);
    final l = context.l10n;

    final backdrop = SizedBox(
      height: 420,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 36, sigmaY: 36, tileMode: TileMode.clamp),
              child: CoverImage(book: book, withText: false),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [surface.withValues(alpha: .5), surface],
                stops: const [0, .95],
              ),
            ),
          ),
        ],
      ),
    );

    return ListView(
      key: PageStorageKey('book-${book.id}'),
      children: [
        Stack(
          children: [
            backdrop,
            Padding(
              padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.only(right: 10),
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                    ),
                    onPressed: () => context.canPop() ? context.pop() : context.go('/library/${book.libraryId}'),
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: Text(l.back),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, box) {
                      final wide = box.maxWidth >= 620;
                      final cover = SizedBox(
                        width: wide ? 230 : 150,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            boxShadow: [BoxShadow(color: Color(0x701F2041), blurRadius: 26, offset: Offset(0, 12))],
                          ),
                          child: ReadingCover(book: book),
                        ),
                      );
                      final info = BookInfo(book: book, series: series);
                      return wide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                cover,
                                const SizedBox(width: 36),
                                Expanded(child: info),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [cover, const SizedBox(height: 20), info],
                            );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        if (book.source is PartedBook) BookParts(key: ValueKey(book.id), book: book),
        if (series != null) BookSeriesTile(series: series),
        if (series != null)
          Shelf(
            title: l.moreFrom(series.name),
            books: (series.books ?? const <Book>[]).where((b) => b.id != book.id).toList(),
            link: '/series/${series.id}',
          ),
        // at the very bottom: what fits this title (#48)
        // again once the details name the series
        BookSuggestions(key: ValueKey('suggestions ${book.id} ${series?.id}'), book: book, series: series),
        const SizedBox(height: 24),
      ],
    );
  }
}
