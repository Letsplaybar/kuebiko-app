import 'package:url_launcher/url_launcher.dart';

import '../../generated/i18n/app_localizations.dart';

/// Opens a page of a source (AniList, MangaBaka, aniSearch) outside of the app.
void openSource(String? url) {
  final uri = Uri.tryParse(url ?? '');
  if (uri == null || !uri.hasScheme) return;
  launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// What the status of a series at AniList or MangaBaka means; aniSearch writes it in German itself.
String statusLabel(AppLocalizations l, String status) => switch (status.toLowerCase()) {
  'releasing' => l.statusReleasing,
  'finished' || 'completed' => l.statusFinished,
  'hiatus' => l.statusHiatus,
  'cancelled' => l.statusCancelled,
  'not_yet_released' || 'upcoming' => l.statusUpcoming,
  _ => status,
};
