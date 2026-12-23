import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/series.dart';
import '../../data/models/book.dart';
import '../../l10n.dart';
import '../../theme/brand.dart';
import '../../theme/dimens.dart';
import '../../widget/cover/cover.dart';
import '../../widget/cover/cover_image.dart';
import '../../widget/cover/series_cover_image.dart';

/// The series of a book with its cover and main data (#29); a tap opens the series page.
class BookSeriesTile extends StatelessWidget {
  const BookSeriesTile({required this.series});

  final Series series;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final gutter = Dimens.gutter(context);
    final books = series.books ?? const <Book>[];
    final source = series.source;
    final facts = [
      if (series.author.isNotEmpty) series.author,
      if (books.isNotEmpty) '${l.volumes}: ${books.length}',
      if (source.genres.isNotEmpty) source.genres.take(3).join(', '),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.push('/series/${series.id}'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: AspectRatio(
                      aspectRatio: Cover.aspectRatio,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: SeriesCoverImage(
                          series: series,
                          fallback: books.isEmpty ? const ColoredBox(color: Brand.shadow) : CoverImage(book: books.first),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(series.name, style: text.titleMedium),
                        if (facts.isNotEmpty) Text(facts.join(' · '), style: text.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
