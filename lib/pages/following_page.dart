import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api show FollowedSeries;

import '../data/app_state.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';
import '../widget/poster_grid.dart';
import '../widget/series_card.dart';
import 'message_page.dart';

/// The series the user follows (#31), the latest first.
class FollowingPage extends StatefulWidget {
  const FollowingPage({super.key});

  @override
  State<FollowingPage> createState() => _FollowingPageState();
}

class _FollowingPageState extends State<FollowingPage> {
  late Future<List<api.FollowedSeries>> _follows;
  int? _seen;

  Future<List<api.FollowedSeries>> _load() async => AppScope.read(context).server?.follows.list() ?? [];

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    // again when a series is followed or left
    if (_seen != state.followChanges) {
      _seen = state.followChanges;
      _follows = _load();
    }
    return FutureBuilder<List<api.FollowedSeries>>(
      future: _follows,
      builder: (context, snapshot) {
        if (snapshot.hasError) return ErrorPanel(error: snapshot.error!, onRetry: () => setState(() => _follows = _load()));
        final follows = snapshot.data;
        if (follows == null) return const Center(child: CircularProgressIndicator());
        // only what this app has loaded; a series that is gone is left out
        final series = [for (final follow in follows) ?state.series(follow.seriesId)];
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PageTitle(l.followedSeries),
                    const SizedBox(height: 8),
                    Text(series.isEmpty ? l.noFollowedSeries : l.followedSeriesHint, style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
            SliverPosterGrid(itemCount: series.length, itemBuilder: (_, i) => SeriesCard(series: series[i])),
          ],
        );
      },
    );
  }
}
