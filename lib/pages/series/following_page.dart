import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api show FollowedSeries, Release;

import '../../data/app_scope.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../widget/common/error_panel.dart';
import '../../widget/library/sliver_poster_grid.dart';
import '../../widget/series/release_list.dart';
import '../../widget/series/series_card.dart';
import '../../widget/common/page_title.dart';

/// The series the user follows (#31), the latest first.
class FollowingPage extends StatefulWidget {
  const FollowingPage({super.key});

  @override
  State<FollowingPage> createState() => _FollowingPageState();
}

class _FollowingPageState extends State<FollowingPage> {
  late Future<List<api.FollowedSeries>> _follows;
  late Future<List<api.Release>> _releases;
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
      _releases = state.server?.releases.list().catchError((_) => <api.Release>[]) ?? Future.value(const []);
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
            // new and announced volumes of these series in shops (#32)
            SliverToBoxAdapter(
              child: FutureBuilder<List<api.Release>>(
                future: _releases,
                builder: (context, snapshot) => ReleaseList(releases: snapshot.data ?? const [], withSeries: true),
              ),
            ),
            SliverPosterGrid(itemCount: series.length, itemBuilder: (_, i) => SeriesCard(series: series[i])),
          ],
        );
      },
    );
  }
}
