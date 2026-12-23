import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api show KuebikoSeries;

import '../../data/app_state.dart';
import '../../data/app_scope.dart';
import '../../data/models/series.dart';
import '../../l10n.dart';
import '../common/error_panel.dart';
import '../common/feedback.dart';

/// Follow a series (#31): a tap follows it, the button of a followed series opens what to hear about and the way out.
class FollowButton extends StatelessWidget {
  const FollowButton({super.key, required this.series});

  final Series series;

  /// Only series of a Kuebiko server can be followed.
  static bool offered(AppState state, Series series) => state.server != null && series.source is api.KuebikoSeries;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final follow = series.source.follow;
    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } catch (error) {
        if (context.mounted) say(context, describeError(context.l10n, error));
      }
    }

    if (follow == null) {
      return FilledButton.tonalIcon(
        onPressed: () => run(() => state.follow(series)),
        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
        label: Text(l.follow),
      );
    }
    return MenuAnchor(
      builder: (context, controller, _) => FilledButton.icon(
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.bookmark_added, size: 18),
        label: Text(l.following),
      ),
      menuChildren: [
        CheckboxMenuButton(
          value: follow.newVolumes,
          closeOnActivate: false,
          onChanged: (on) => run(() => state.follow(series, newVolumes: on ?? false)),
          child: Text(l.followNewVolumes),
        ),
        CheckboxMenuButton(
          value: follow.releases,
          closeOnActivate: false,
          onChanged: (on) => run(() => state.follow(series, releases: on ?? false)),
          child: Text(l.followReleases),
        ),
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(Icons.bookmark_remove_outlined),
          onPressed: () => run(() => state.unfollow(series)),
          child: Text(l.unfollow),
        ),
      ],
    );
  }
}
