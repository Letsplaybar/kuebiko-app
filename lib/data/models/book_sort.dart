import 'package:kuebiko_client/kuebiko_client.dart' as api;

// What the pages show. These objects wrap those of the client library and are filled step by step:
// a list only has names, the rest comes when a book gets on the screen.

enum BookSort {
  name(api.BookSorting.name),
  upload(api.BookSorting.upload),
  published(api.BookSorting.published),
  author(api.BookSorting.author),
  number(api.BookSorting.number);

  const BookSort(this.sorting);
  final api.BookSorting sorting;

  /// The sorting named in an address (`?sort=upload`), or null.
  static BookSort? parse(String? name) => BookSort.values.where((sort) => sort.name == name).firstOrNull;

  /// Dates are looked at newest first.
  bool get newestFirst => this == BookSort.upload || this == BookSort.published;
}
