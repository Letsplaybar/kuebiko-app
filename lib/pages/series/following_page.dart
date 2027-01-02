import 'package:event/event.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api show Release;

import '../../data/app_state.dart';
import '../../data/models/series.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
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
  final List<Series> _followSeries = [];
  final List<api.Release> _releases = [];
  final AppState state = GetIt.instance<AppState>();
  bool dataLoaded = false;

  @override
  void initState() {
    state.server?.follows.list().then((follows) {
      final series = [for (final follow in follows) ?state.series(follow.seriesId)];
      setState(() {
        _followSeries.addAll(series);
        dataLoaded = true;
      });
    });
    state.server?.releases.list().then((releases) => _releases.addAll(releases));
    state.seriesFollowedEvent.subscribe(onFollowedSeries);
    state.seriesUnfollowedEvent.subscribe(onUnfollowedSeries);
    super.initState();
  }

  void onUnfollowedSeries(Value<Series> seriesValue) {
    setState(() {
      _followSeries.removeWhere((series) => seriesValue.value.id == series.id);
    });
  }

  void onFollowedSeries(Value<Series> seriesValue) {
    setState(() {
      _followSeries.add(seriesValue.value);
    });
  }

  Widget content() {
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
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
                Text(_followSeries.isEmpty ? l.noFollowedSeries : l.followedSeriesHint, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        // new and announced volumes of these series in shops (#32)
        SliverToBoxAdapter(
          child: ReleaseList(releases: _releases, withSeries: true),
        ),
        SliverPosterGrid(
            itemCount: _followSeries.length,
            itemBuilder: (_, i) => SeriesCard(series: _followSeries[i])
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!dataLoaded) return const Center(child: CircularProgressIndicator());
    return content();
  }

  @override
  void dispose() {
    state.seriesFollowedEvent.unsubscribe(onFollowedSeries);
    state.seriesUnfollowedEvent.unsubscribe(onUnfollowedSeries);
    super.dispose();
  }
}
