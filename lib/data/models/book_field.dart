import 'package:kuebiko_client/kuebiko_client.dart' as api;

/// Metadata fields that can be locked, with their names in the API.
enum BookField {
  name('name'),
  author('author'),
  series('series'),
  number('number_of_volume'),
  type('type'),
  language('language'),
  publisher('publisher'),
  releaseDate('release_date'),
  ageRating('age_rating'),
  genre('genre'),
  tag('tag'),
  description('description'),
  isbn('isbn');

  const BookField(this.api);
  final String api;

  static BookField? of(String name) => values.where((field) => field.api == name).firstOrNull;
}

/// The formats a server can deliver; the others of [api.Formats] are outdated.
const List<api.Formats> bookFormats = [api.Formats.epub, api.Formats.pdf, api.Formats.cbz];
