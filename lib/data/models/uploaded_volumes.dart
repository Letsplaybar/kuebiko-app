import 'book.dart';
import 'series.dart';

/// Several volumes of one series that were uploaded lately: the shelf shows the series once.
class UploadedVolumes {
  UploadedVolumes(this.series, this.books);

  final Series series;

  /// The newest first, at least two.
  final List<Book> books;

  /// The lowest and the highest volume number among them; `null` when the volumes have none.
  (num, num)? get range {
    final numbers = [for (final book in books) ?book.number];
    if (numbers.length != books.length) return null;
    numbers.sort();
    return (numbers.first, numbers.last);
  }
}
