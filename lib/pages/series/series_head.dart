import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../data/app_state.dart';
import '../../data/models/book.dart';
import '../../data/models/series.dart';
import '../../dialogs/edit_dialog.dart' show typeLabel;
import '../../l10n.dart';
import '../../theme/brand.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import '../../widget/cover/cover.dart';
import '../../widget/cover/cover_image.dart';
import '../../widget/cover/series_cover_image.dart';
import '../../widget/series/follow_button.dart';
import '../../widget/series/series_menu.dart';
import '../../widget/series/series_sections.dart';
import '../../widget/common/page_title.dart';
import '../library/term_links.dart';

class SeriesHead extends StatelessWidget {
  const SeriesHead({
    super.key,
    required this.series,
    required this.books,
    required this.details,
    required this.onDelete,
    required this.onEditSources,
  });

  final Series series;
  final List<Book> books;
  final api.SeriesDetails? details;
  final VoidCallback onDelete;
  final VoidCallback? onEditSources;

  @override
  Widget build(BuildContext context) {
    final state = GetIt.instance<AppState>();
    final library = state.library(series.libraryId);
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final gutter = Dimens.gutter(context);
    final source = series.source;
    final details = this.details;

    final total = source.numberOfVolumes;
    final facts = [
      (l.volumes, total != null && total > books.length ? l.volumesOf(books.length, total) : '${books.length}'),
      if (source.bookType != null) (l.type, typeLabel(l, source.bookType!)),
      if (source.publisher.isNotEmpty) (l.publisher, source.publisher),
      if (source.language.isNotEmpty) (l.language, source.language),
      if (source.ageRatingText?.isNotEmpty ?? false) (l.ageRating, source.ageRatingText!),
    ];

    // the own description first; without one the German one from aniSearch, which needs its link next to it
    final synopsis = details?.anisearch?.synopsis;
    // "." or blanks from an import are no description (#74)
    final ownDescription = RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(source.description);

    final cover = SizedBox(
      width: Dimens.isCompact(context) ? 130 : 190,
      child: AspectRatio(
        aspectRatio: Cover.aspectRatio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: source.hasCover || books.isEmpty
              ? SeriesCoverImage(
                  series: series,
                  fallback: books.isEmpty ? const ColoredBox(color: Brand.shadow) : CoverImage(book: books.first),
                )
              : CoverImage(book: books.first),
        ),
      ),
    );

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageTitle(series.name),
        if (series.author.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(series.author, style: text.titleMedium),
        ],
        if (details != null) ...[
          const SizedBox(height: 12),
          _SourceChips(details: details),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 28,
          runSpacing: 12,
          children: [
            for (final (label, value) in facts)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: text.bodySmall),
                  Text(value, style: text.titleSmall),
                ],
              ),
            if (source.genres.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.genres, style: text.bodySmall),
                  // to the works of the library with the same genre (#55)
                  if (library != null && state.hasAuthors(library))
                    TermLinks(library: library.id, names: source.genres)
                  else
                    Text(source.genres.join(', '), style: text.titleSmall),
                ],
              ),
          ],
        ),
        if (FollowButton.offered(state, series) || SeriesActions.canManage() || onEditSources != null) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (FollowButton.offered(state, series)) FollowButton(series: series),
              if (onEditSources != null)
                OutlinedButton.icon(
                  onPressed: onEditSources,
                  icon: const Icon(Icons.link, size: 18),
                  label: Text(l.sourceIds),
                ),
              // like a book (#43): edit with locks, delete with the volumes and their files
              if (SeriesActions.canManage()) ...[
                OutlinedButton.icon(
                  onPressed: () => SeriesActions.edit(context, series),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(l.editMetadata),
                ),
                OutlinedButton.icon(
                  onPressed: () => SeriesActions.refresh(context, series),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(l.reloadSeriesMetadata),
                ),
                OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(books.isEmpty ? l.deleteSeries : l.deleteOnServer),
                ),
              ],
            ],
          ),
        ],
      ],
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (library != null)
            TextButton.icon(
              style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 10)),
              onPressed: () => context.go('/library/${library.id}/series'),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: Text(l.seriesIn(library.name)),
            ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) => box.maxWidth >= 560
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [cover, const SizedBox(width: 28), Expanded(child: info)],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [cover, const SizedBox(height: 16), info],
                  ),
          ),
          if (ownDescription || synopsis != null)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      ownDescription ? source.description : synopsis!,
                      style: text.bodyLarge?.copyWith(height: 1.5),
                    ),
                    if (!ownDescription)
                      TextButton.icon(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () => openSource(details?.anisearch?.url),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: Text(l.descriptionFrom('aniSearch')),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Score and status at each source; a tap opens the entry there.
class _SourceChips extends StatelessWidget {
  const _SourceChips({required this.details});

  final api.SeriesDetails details;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final anilist = details.anilist, mangabaka = details.mangabaka, anisearch = details.anisearch;
    String join(List<String?> parts) => parts.whereType<String>().where((p) => p.isNotEmpty).join(' · ');
    String? status(String? value) => value == null ? null : statusLabel(l, value);
    final bySource = {
      if (anilist != null)
        'anilist': ('AniList', join(['${anilist.averageScore ?? ''}', status(anilist.status)]), anilist.url),
      if (mangabaka != null)
        'mangabaka': ('MangaBaka', join(['${mangabaka.rating ?? ''}', status(mangabaka.status)]), mangabaka.url),
      if (anisearch != null)
        'anisearch': (
          'aniSearch',
          join([
            '${anisearch.score ?? ''}',
            anisearch.rank == null ? null : l.rankNumber(anisearch.rank!),
            anisearch.status,
          ]),
          anisearch.url,
        ),
    };
    // in the order of the sources in the settings (#64)
    final chips = [for (final source in details.sourceOrder) ?bySource[source]];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (name, value, url) in chips)
          Tooltip(
            message: l.openAt(name),
            child: ActionChip(
              avatar: Icon(Icons.star_rounded, size: 18, color: KuebikoColors.of(context).accentText),
              label: Text(value.isEmpty ? name : '$name  $value'),
              onPressed: () => openSource(url),
            ),
          ),
      ],
    );
  }
}
