import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'series_sections.dart';

/// The text of a notification about a volume in shops (#32), or null for other kinds.
String? releaseText(BuildContext context, api.KuebikoNotification n) {
  final l = context.l10n;
  final volume = n.release;
  if (volume == null) return null;
  if (n.isAnnouncement) return l.releaseAnnounced(n.seriesName ?? '', volume.number, volume.dateText ?? '');
  if (n.isRelease) return l.releaseOut(n.seriesName ?? '', volume.number);
  return null;
}

/// New and announced volumes in shops (#32): number, date, publisher and ISBN; a tap opens the link (Google Books or
/// aniSearch). Kuebiko buys nothing itself. Nothing at all when the list is empty.
class ReleaseList extends StatelessWidget {
  const ReleaseList({super.key, required this.releases, this.withSeries = false});

  final List<api.Release> releases;

  /// Names the series too, for a list of several series.
  final bool withSeries;

  @override
  Widget build(BuildContext context) {
    if (releases.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    final colors = KuebikoColors.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.releasesInShops, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          for (final release in releases)
            ListTile(
              key: ValueKey('release-${release.id}'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                release.volume.available ? Icons.storefront_outlined : Icons.event_outlined,
                color: release.volume.available ? null : colors.muted,
              ),
              title: Text(withSeries ? '${release.seriesName} · ${l.volumeNumber(release.volume.number)}' : l.volumeNumber(release.volume.number)),
              subtitle: Text([
                if (release.title != null) release.title!,
                if (release.volume.dateText case final date?)
                  release.volume.available ? l.releaseOutOn(date) : l.releaseComesOut(date),
                if (!release.volume.available && release.volume.dateText == null) l.releaseAnnouncedShort,
                ?release.volume.publisher,
                if (release.volume.isbn case final isbn?) 'ISBN $isbn',
                if (release.onServer) l.releaseOnServer,
              ].join(' · ')),
              trailing: release.volume.url == null ? null : const Icon(Icons.open_in_new, size: 18),
              onTap: release.volume.url == null ? null : () => openSource(release.volume.url),
            ),
        ],
      ),
    );
  }
}
