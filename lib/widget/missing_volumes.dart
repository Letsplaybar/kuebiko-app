import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'series_sections.dart';

/// The volumes of a series that are not on the server (#69), by number, with what is known and a search in the Kobo
/// store. The volume after the last one read is marked. Nothing at all when every volume is there.
class MissingVolumes extends StatelessWidget {
  const MissingVolumes({super.key, required this.volumes, this.next});

  final List<api.MissingVolume> volumes;

  /// The number after the volume read last, if it is missing.
  final int? next;

  @override
  Widget build(BuildContext context) {
    if (volumes.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    final colors = KuebikoColors.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.missingVolumes, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          for (final missing in volumes)
            ListTile(
              key: ValueKey('missing-${missing.volume.number}'),
              contentPadding: EdgeInsets.zero,
              leading: SizedBox(
                width: 40,
                height: 56,
                child: missing.coverUrl == null
                    ? Icon(Icons.menu_book_outlined, color: colors.muted)
                    : Image.network(
                        missing.coverUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(Icons.menu_book_outlined, color: colors.muted),
                      ),
              ),
              title: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l.volumeNumber(missing.volume.number)),
                  if (missing.volume.number == next)
                    Chip(
                      label: Text(l.upNext),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                ],
              ),
              subtitle: Text([
                ?missing.title,
                if (missing.volume.dateText case final date?)
                  missing.volume.available ? l.releaseOutOn(date) : l.releaseComesOut(date),
                if (!missing.volume.available && missing.volume.dateText == null) l.releaseAnnouncedShort,
                ?missing.volume.publisher,
                if (missing.priceAmount case final amount?)
                  NumberFormat.simpleCurrency(
                    locale: Localizations.localeOf(context).toString(),
                    name: missing.priceCurrency ?? 'USD',
                  ).format(amount / 100),
                if (missing.volume.isbn case final isbn?) 'ISBN $isbn',
              ].join(' · ')),
              trailing: Wrap(
                spacing: 4,
                children: [
                  for (final (shop, url) in [
                    ('Kobo', missing.koboUrl),
                    ('BookWalker', missing.bookwalkerUrl),
                    ('J-Novel Club', missing.jncUrl),
                  ])
                    if (url != null)
                      TextButton.icon(
                        onPressed: () => openSource(url),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: Text(shop),
                      ),
                ],
              ),
            ),
          // the license of the data of BookWalker asks for it (#53)
          if (volumes.any((missing) => missing.fromBookwalker))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(l.bookwalkerAttribution, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.muted)),
            ),
        ],
      ),
    );
  }
}
