import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../data/app_state.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import 'cover.dart';
import 'series_sections.dart';

/// The colours of the shops on their buttons (#69).
abstract final class ShopColors {
  static const kobo = Color(0xFFBF0000);
  static const bookwalker = Color(0xFF111111);
  static const jnc = Color(0xFF0057A8);
}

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

/// One volume that is not on the server: the cover as on a [BookCard], below it title, number and date, the price
/// and the shops.
class MissingVolumeCard extends StatelessWidget {
  const MissingVolumeCard({super.key, required this.missing, this.isNext = false, this.seriesId = 0});

  final api.MissingVolume missing;
  final bool isNext;
  final int seriesId;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = KuebikoColors.of(context);
    final volume = missing.volume;
    final number = l.volumeNumber(volume.number);
    final date = switch (volume.dateText) {
      final date? => volume.available ? l.releaseOutOn(date) : l.releaseComesOut(date),
      null => null, // the badge on the cover says it is announced
    };
    final shops = [
      ('BookWalker', missing.bookwalkerUrl, ShopColors.bookwalker),
      ('Kobo', missing.koboUrl, ShopColors.kobo),
      ('J-Novel Club', missing.jncUrl, ShopColors.jnc),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.shadow.withValues(alpha: .25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: AspectRatio(
            aspectRatio: Cover.aspectRatio,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _MissingCover(missing: missing, seriesId: seriesId),
                  if (isNext)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: _Badge(text: l.upNext, color: Brand.highlight),
                    ),
                  if (!volume.available)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: _Badge(text: l.releaseAnnouncedShort, color: Brand.shadow),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          missing.title ?? number,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(height: 1.15),
        ),
        Text(
          [if (missing.title != null) number, ?date].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(height: 1.25),
        ),
        if (volume.publisher != null || volume.isbn != null)
          Text(
            [?volume.publisher, if (volume.isbn case final isbn?) 'ISBN $isbn'].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(height: 1.25, color: colors.muted),
          ),
        if (missing.priceAmount case final amount?) ...[
          const SizedBox(height: 6),
          Text(
            NumberFormat.simpleCurrency(
              locale: Localizations.localeOf(context).toString(),
              name: missing.priceCurrency ?? 'USD',
            ).format(amount / 100),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: colors.accentText),
          ),
        ],
        const SizedBox(height: 6),
        for (final (shop, url, color) in shops)
          if (url != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: SizedBox(
                width: double.infinity,
                height: 32,
                child: FilledButton.icon(
                  onPressed: () => openSource(url),
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    // black on the dark page needs an edge
                    side: color == ShopColors.bookwalker
                        ? BorderSide(color: Colors.white.withValues(alpha: .24))
                        : null,
                    textStyle: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  icon: const Icon(Icons.open_in_new, size: 14),
                  label: Text(shop, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
      ],
    );
  }
}

/// The cover Kuebiko keeps (#69), else the one of the shop, else one drawn in the colours of the series.
class _MissingCover extends StatelessWidget {
  const _MissingCover({required this.missing, required this.seriesId});

  final api.MissingVolume missing;
  final int seriesId;

  @override
  Widget build(BuildContext context) {
    final number = missing.volume.number;
    final drawn = CoverPattern(
      seed: seriesId,
      volume: number,
      child: Center(
        child: Text(
          '$number',
          style: const TextStyle(
            fontFamily: 'Roboto Condensed',
            fontWeight: FontWeight.w700,
            fontSize: 28,
            color: Colors.white70,
          ),
        ),
      ),
    );
    Widget network(String? url) => url == null
        ? drawn
        : Image.network(url, fit: BoxFit.cover, excludeFromSemantics: true, errorBuilder: (_, _, _) => drawn);
    final release = missing.coverRelease;
    final releases = AppScope.read(context).server?.releases;
    if (release == null || releases == null) return network(missing.coverUrl);
    return FutureBuilder<Uint8List?>(
      future: _covers[release] ??= releases
          .cover(release, maxWidth: 480)
          .then<Uint8List?>((b) => b, onError: (_) => null),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done) return drawn;
        if (bytes == null || bytes.isEmpty) return network(missing.coverUrl);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => network(missing.coverUrl),
        );
      },
    );
  }

  /// Loaded once per release while the app runs, also when the page is built again.
  static final Map<int, Future<Uint8List?>> _covers = {};
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Brand.background, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
