import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../../l10n.dart';

/// The text of a notification about a volume in shops (#32), or null for other kinds.
String? releaseText(BuildContext context, api.KuebikoNotification n) {
  final l = context.l10n;
  final volume = n.release;
  if (volume == null) return null;
  if (n.isAnnouncement) return l.releaseAnnounced(n.seriesName ?? '', volume.number, volume.dateText ?? '');
  if (n.isRelease) return l.releaseOut(n.seriesName ?? '', volume.number);
  return null;
}
