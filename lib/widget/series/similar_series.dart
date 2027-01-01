import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../data/app_state.dart';
import '../../l10n.dart';
import '../cover/cover.dart';
import 'series_card.dart';
import 'section_row.dart';
import 'elsewhere_tile.dart';

/// Similar series: those on this server first, then the ones elsewhere (#27, #48).
class SimilarSeries extends StatelessWidget {
  const SimilarSeries({super.key, required this.suggestions});

  final api.SeriesSuggestions suggestions;

  @override
  Widget build(BuildContext context) {
    final state = GetIt.instance<AppState>();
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
