import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../data/app_state.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import 'missing_volume_card.dart';

/// New and announced volumes in shops (#32) as cards like the volumes not on the server (#77): cover, number and date,
/// the price and a button for each shop. Kuebiko buys nothing itself. Nothing at all when the list is empty.
class ReleaseList extends StatefulWidget {
  const ReleaseList({super.key, required this.releases, this.withSeries = false});

  final List<api.Release> releases;

  /// Names the series too, for a list of several series.
  final bool withSeries;

  @override
  State<ReleaseList> createState() => _ReleaseListState();
}

class _ReleaseListState extends State<ReleaseList> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    // the book of a volume on the server arrives with the lists and goes with its deletion
    state.booksLoadedEvent.subscribe(_update);
    state.listsLoadedEvent.subscribe(_update);
    state.bookDeletedEvent.subscribe(_update);
    state.seriesDeletedEvent.subscribe(_update);
  }

  void _update(_) {
    setState(() {});
  }

  @override
  void dispose() {
    state.booksLoadedEvent.unsubscribe(_update);
    state.listsLoadedEvent.unsubscribe(_update);
    state.bookDeletedEvent.unsubscribe(_update);
    state.seriesDeletedEvent.unsubscribe(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ReleaseList(:releases, :withSeries) = widget;
    if (releases.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    final compact = Dimens.isCompact(context);
    // the columns of the series below (SliverPosterGrid)
    final gap = compact ? 12.0 : 20.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.releasesInShops, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final columns = ((box.maxWidth + gap) / ((compact ? 112 : 160) + gap)).floor().clamp(2, 14);
              final width = (box.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: 24,
                children: [
                  for (final release in releases)
                    SizedBox(
                      key: ValueKey('release-${release.id}'),
                      width: width,
                      child: MissingVolumeCard(
                        missing: release.card,
                        seriesId: release.seriesId,
                        seriesName: withSeries ? release.seriesName : null,
                        onServer: release.onServer,
                        book: release.bookId == null ? null : state.book(release.bookId!),
                      ),
                    ),
                ],
              );
            },
          ),
          // the license of the data of BookWalker asks for it (#53)
          if (releases.any((release) => release.card.fromBookwalker))
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                l.bookwalkerAttribution,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: KuebikoColors.of(context).muted),
              ),
            ),
        ],
      ),
    );
  }
}
