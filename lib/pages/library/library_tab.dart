
enum LibraryTab {
  dashboard(''),
  all('/all'),
  series('/series'),
  authors('/authors'),
  genres('/genres');

  const LibraryTab(this.path);
  final String path;
}
