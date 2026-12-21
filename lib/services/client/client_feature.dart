import 'package:event/event.dart';

enum ClientFeature {
  deleteOnServer,
  downloadEbooks,
  userManagement,
  serverSettings,
  series,
  uploadEbooks,
  libraries,
  progressCache,
  librariesCache,
  ebooksCache,
  seriesCache,
  ebookMetadataCache
}

Event clientsLoaded = Event();
