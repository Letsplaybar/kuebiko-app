import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../theme/kuebiko_colors.dart';
import 'missing_volume_card.dart';

/// The volumes of a series that are not on the server (#69, #53) as cards like those of the volumes on it: cover,
/// title, what is known, the price and a button for each shop that has the volume. The volume after the last one read
/// is marked. Nothing at all when every volume is there.
class MissingVolumes extends StatelessWidget {
  const MissingVolumes({super.key, required this.volumes, this.next, this.seriesId = 0});

  final List<api.MissingVolume> volumes;

  /// The number after the volume read last, if it is missing.
  final int? next;

  /// For the drawn cover of a volume without a picture, in the colours of the series.
  final int seriesId;

  @override
  Widget build(BuildContext context) {
    if (volumes.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    final compact = Dimens.isCompact(context);
    // the columns of the volumes above (SliverPosterGrid)
    final gap = compact ? 12.0 : 20.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.missingVolumes, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final columns = ((box.maxWidth + gap) / ((compact ? 112 : 160) + gap)).floor().clamp(2, 14);
              final width = (box.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: 24,
                children: [
                  for (final missing in volumes)
                    SizedBox(
                      key: ValueKey('missing-${missing.volume.number}'),
                      width: width,
                      child: MissingVolumeCard(
                        missing: missing,
                        isNext: missing.volume.number == next,
                        seriesId: seriesId,
                      ),
                    ),
                ],
              );
            },
          ),
          // the license of the data of BookWalker asks for it (#53)
          if (volumes.any((missing) => missing.fromBookwalker))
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
