import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import 'series_sections.dart';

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
