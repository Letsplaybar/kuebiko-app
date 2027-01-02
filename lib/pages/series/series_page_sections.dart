import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../data/models/book.dart';
import '../../data/models/series.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import '../../widget/series/missing_volumes.dart';
import '../../widget/series/section_row.dart';
import '../../widget/series/person_tile.dart';
import '../../widget/series/similar_series.dart';
import '../../widget/series/series_review_list.dart';

/// Below the volumes: writers, characters, reviews, similar series and where the data comes from.
class SeriesPageSections extends StatelessWidget {
  const SeriesPageSections({super.key, required this.series, required this.details, required this.suggestions, required this.missing});

  final Future<List<api.MissingVolume>> missing;

  /// The number after the highest volume read or being read.
  int? _next() {
    final read = [
      for (final book in series.books ?? const <Book>[])
        if ((book.isFinished || book.isReading) && book.number != null) book.number!.floor(),
    ];
    return read.isEmpty ? null : read.reduce((a, b) => a > b ? a : b) + 1;
  }

  final Series series;
  final api.SeriesDetails? details;
  final Future<api.SeriesSuggestions?> suggestions;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final details = this.details;
    final gutter = Dimens.gutter(context);
    final named = {
      if (details?.anilist != null) 'anilist': 'AniList',
      if (details?.anisearch != null) 'anisearch': 'aniSearch',
      if (details?.mangabaka != null) 'mangabaka': 'MangaBaka (CC BY-NC-SA 4.0)',
    };
    final sources = [for (final source in details?.sourceOrder ?? const <String>[]) ?named[source]];
    // main characters first, as AniList and aniSearch name the role
    int rank(api.SeriesPerson person) => person.role.toUpperCase() == 'MAIN' ? 0 : 1;
    final characters = [...?details?.characters]..sort((a, b) => rank(a).compareTo(rank(b)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (details != null) ...[
          SectionRow(
            title: l.staffTitle,
            height: PersonTile.height,
            children: [for (final person in details.staff) PersonTile(person: person)],
          ),
          SectionRow(
            title: l.charactersTitle,
            height: PersonTile.height,
            children: [for (final person in characters) PersonTile(person: person)],
          ),
        ],
        // the volumes that are not on the server, new and announced ones among them (#69, #32)
        FutureBuilder<List<api.MissingVolume>>(
          future: missing,
          builder: (context, snapshot) =>
              MissingVolumes(volumes: snapshot.data ?? const [], next: _next(), seriesId: series.id),
        ),
        SeriesReviewList(key: ValueKey('reviews-${series.id}'), series: series.source),
        FutureBuilder<api.SeriesSuggestions?>(
          future: suggestions,
          builder: (context, snapshot) =>
              snapshot.data == null ? const SizedBox.shrink() : SimilarSeries(suggestions: snapshot.data!),
        ),
        if (sources.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, 4, gutter, 32),
            child: Text(
              l.dataFrom(sources.join(', ')),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: KuebikoColors.of(context).muted),
            ),
          ),
      ],
    );
  }
}
