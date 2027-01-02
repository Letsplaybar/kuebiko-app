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
  /// The reading position is kept by the provider, too, as page of its books.
  serverProgress,
  librariesCache,
  ebooksCache,
  seriesCache,
  ebookMetadataCache
}

Event clientsLoaded = Event();
