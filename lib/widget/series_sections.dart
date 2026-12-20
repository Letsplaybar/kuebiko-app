import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../generated/i18n/app_localizations.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'cover.dart';
import 'series_card.dart';

/// Opens a page of a source (AniList, MangaBaka, aniSearch) outside of the app.
void openSource(String? url) {
  final uri = Uri.tryParse(url ?? '');
  if (uri == null || !uri.hasScheme) return;
  launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// What the status of a series at AniList or MangaBaka means; aniSearch writes it in German itself.
String statusLabel(AppLocalizations l, String status) => switch (status.toLowerCase()) {
  'releasing' => l.statusReleasing,
  'finished' || 'completed' => l.statusFinished,
  'hiatus' => l.statusHiatus,
  'cancelled' => l.statusCancelled,
  'not_yet_released' || 'upcoming' => l.statusUpcoming,
  _ => status,
};

/// A titled row that scrolls sideways; without children it takes no space.
class SectionRow extends StatelessWidget {
  const SectionRow({super.key, required this.title, required this.height, required this.children});

  final String title;
  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final gutter = Dimens.gutter(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          SizedBox(
            height: height,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: gutter),
              itemCount: children.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (_, i) => children[i],
            ),
          ),
        ],
      ),
    );
  }
}

/// A picture that arrives later; [placeholder] until then and without one. Fetched once per [owner], also
/// when the row is built again while scrolling.
class LoadedPicture extends StatelessWidget {
  const LoadedPicture({super.key, required this.owner, required this.load, required this.placeholder});

  final Object owner;
  final Future<Uint8List?> Function() load;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _pictures[owner] ??= load().catchError((_) => null),
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes == null || bytes.isEmpty) return placeholder;
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => placeholder,
      );
    },
  );

  static final _pictures = Expando<Future<Uint8List?>>();
}

/// A writer, artist or character: round picture, name, role; a tap opens its page at the source.
class PersonTile extends StatelessWidget {
  const PersonTile({super.key, required this.person});

  final api.SeriesPerson person;

  static const width = 104.0;
  static const height = 168.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = KuebikoColors.of(context);
    final initials = person.name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.isEmpty ? '' : w[0]).join();
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(child: Text(initials.toUpperCase(), style: text.titleLarge?.copyWith(color: colors.muted))),
    );
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: person.url == null ? null : () => openSource(person.url),
        child: Column(
          children: [
            ClipOval(
              child: SizedBox.square(
                dimension: 88,
                child: person.hasImage
                    ? LoadedPicture(owner: person, load: () => person.image(maxWidth: 176), placeholder: placeholder)
                    : placeholder,
              ),
            ),
            const SizedBox(height: 8),
            Text(person.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: text.bodyMedium),
            Text(
              person.role,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// A series that is not on this server, with a link to its source.
class ElsewhereTile extends StatelessWidget {
  const ElsewhereTile({super.key, required this.title});

  final api.AniListTitle title;

  static const width = 128.0;
  static double get height => width / Cover.aspectRatio + 58;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = KuebikoColors.of(context);
    final source = title.source == 'mangabaka' ? 'MangaBaka' : 'AniList';
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: Text(title.title, textAlign: TextAlign.center, maxLines: 5, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
    return SizedBox(
      width: width,
      child: Tooltip(
        message: context.l10n.openAt(source),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => openSource(title.url),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: Cover.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: title.hasImage
                      ? LoadedPicture(owner: title, load: () => title.image(maxWidth: 256), placeholder: placeholder)
                      : placeholder,
                ),
              ),
              const SizedBox(height: 6),
              Text(title.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
              Text(source, style: text.bodySmall?.copyWith(color: colors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Similar series: those on this server first, then the ones elsewhere (#27, #48).
class SimilarSeries extends StatelessWidget {
  const SimilarSeries({super.key, required this.suggestions});

  final api.SeriesSuggestions suggestions;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    const cardWidth = 140.0;
    final here = [for (final s in suggestions.here) ?state.series(int.tryParse(s.id))];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionRow(
          title: l.similarSeries,
          height: cardWidth / Cover.aspectRatio + 64,
          children: [
            for (final series in here) SizedBox(width: cardWidth, child: SeriesCard(series: series)),
          ],
        ),
        SectionRow(
          title: here.isEmpty ? l.similarSeries : l.notOnServer,
          height: ElsewhereTile.height,
          children: [
            for (final title in suggestions.elsewhere) ElsewhereTile(title: title),
          ],
        ),
      ],
    );
  }
}

/// Reviews from AniList (#28): the summary, score and author, a link to the whole text; more on request.
class SeriesReviewList extends StatefulWidget {
  const SeriesReviewList({super.key, required this.series});

  final api.Series series;

  @override
  State<SeriesReviewList> createState() => _SeriesReviewListState();
}

class _SeriesReviewListState extends State<SeriesReviewList> {
  static const perPage = 5;
  final List<api.SeriesReview> _reviews = [];
  api.SeriesReviews? _last;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _more();
  }

  Future<void> _more() async {
    setState(() => _loading = true);
    try {
      final page = await widget.series.reviews(page: (_last?.page ?? 0) + 1, perPage: perPage);
      if (!mounted) return;
      setState(() {
        _last = page;
        _reviews.addAll(page?.reviews ?? const []);
      });
    } catch (_) {
      // a server without reviews, or a failure: the section stays away, the page goes on
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_reviews.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.reviewsTitle, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final review in _reviews) _ReviewTile(review: review),
            if (_last?.hasMore ?? false)
              _loading
                  ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())
                  : TextButton(onPressed: _more, child: Text(l.moreReviews)),
          ],
        ),
      ),
    );
  }
}

class _ReviewTile extends StatefulWidget {
  const _ReviewTile({required this.review});

  final api.SeriesReview review;

  @override
  State<_ReviewTile> createState() => _ReviewTileState();
}

class _ReviewTileState extends State<_ReviewTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = KuebikoColors.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        // long texts are folded; a tap shows all of the summary
        onTap: () => setState(() => _open = !_open),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (review.score != null) ...[
                    Icon(Icons.star_rounded, size: 20, color: colors.accentText),
                    const SizedBox(width: 4),
                    Text('${review.score}', style: text.titleSmall),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(l.reviewBy(review.author), style: text.bodySmall?.copyWith(color: colors.muted)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                review.summary,
                maxLines: _open ? null : 3,
                overflow: _open ? null : TextOverflow.ellipsis,
                style: text.bodyMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  if (review.ratingAmount > 0)
                    Text(
                      l.reviewHelpful(review.rating, review.ratingAmount),
                      style: text.bodySmall?.copyWith(color: colors.muted),
                    ),
                  TextButton.icon(
                    onPressed: () => openSource(review.url),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: Text(l.wholeReview),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
