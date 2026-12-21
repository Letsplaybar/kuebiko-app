
/// The genres and tags of a library, chosen as in the address (`?genre=fantasy,drama&tag=elves`, `?none=1`).
String termsPath(int library, {Iterable<String> genres = const [], Iterable<String> tags = const [], bool none = false}) {
  final query = [
    if (genres.isNotEmpty) 'genre=${genres.map(Uri.encodeQueryComponent).join(',')}',
    if (tags.isNotEmpty) 'tag=${tags.map(Uri.encodeQueryComponent).join(',')}',
    if (none) 'none=1',
  ];
  return '/library/$library/genres${query.isEmpty ? '' : '?${query.join('&')}'}';
}
