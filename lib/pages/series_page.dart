import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../data/app_state.dart';
import '../data/models.dart';
import '../dialogs/edit_dialog.dart' show typeLabel;
import '../dialogs/source_ids_dialog.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/cover.dart';
import '../widget/feedback.dart';
import '../widget/follow_button.dart';
import '../widget/missing_volumes.dart';
import '../widget/poster_grid.dart';
import '../widget/series_menu.dart';
import '../widget/series_sections.dart';
import 'message_page.dart';
import 'terms_page.dart';

/// Everything known about a series (#29): its head with the data of AniList, MangaBaka and aniSearch, the volumes
/// right below, then writers, characters, reviews and similar series. Each part loads on its own; a server or
/// provider without them simply shows less.
class SeriesPage extends StatefulWidget {
  const SeriesPage({super.key, required this.series});

  final Series series;

  @override
  State<SeriesPage> createState() => _SeriesPageState();
}

class _SeriesPageState extends State<SeriesPage> {
  late Future<api.SeriesDetails?> _details = _load(widget.series.source.details);
  late final Future<api.SeriesSuggestions?> _suggestions = _load(widget.series.source.suggestions);

  /// The volumes that are not on the server (#69); none without a Kuebiko server.
  late final Future<List<api.MissingVolume>> _missing =
      AppScope.read(context).server?.releases.missing(widget.series.id).catchError((_) => <api.MissingVolume>[]) ??
      Future.value(const []);

  static Future<T?> _load<T>(Future<T?> Function() load) async {
    try {
      return await load();
    } catch (_) {
      return null;
    }
  }

  Future<void> _editSources(api.SeriesDetails details) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => SourceIdsDialog(series: widget.series, details: details),
    );
    if (saved != true || !mounted) return;
    final reloaded = _load(widget.series.source.details);
    setState(() {
      _details = reloaded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final series = widget.series;
    return Loaded(
      key: ValueKey(series.id),
      load: () => state.loadBooksOf(series),
      builder: (context, loaded, _) {
        final books = series.books ?? loaded;
        return FutureBuilder<api.SeriesDetails?>(
          future: _details,
          builder: (context, snapshot) {
            final details = snapshot.data;
            return SortedBooks(
              books: books,
              initialSort: BookSort.number,
              header: _Head(
                series: series,
                books: books,
                details: details,
                onDelete: () => _delete(context),
                onEditSources: details == null || !state.isAdmin ? null : () => _editSources(details),
              ),
              footer: [
                SliverToBoxAdapter(
                  child: _Sections(series: series, details: details, suggestions: _suggestions, missing: _missing),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _delete(BuildContext context) => SeriesActions.delete(context, widget.series);
}

class _Head extends StatelessWidget {
  const _Head({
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
    final state = AppScope.of(context);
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
        if (FollowButton.offered(state, series) || SeriesActions.canManage(state) || onEditSources != null) ...[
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
              if (SeriesActions.canManage(state)) ...[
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

/// Below the volumes: writers, characters, reviews, similar series and where the data comes from.
class _Sections extends StatelessWidget {
  const _Sections({required this.series, required this.details, required this.suggestions, required this.missing});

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
