import 'package:kuebiko_client/kuebiko_client.dart';

import 'book_part.dart';

/// Books which are split up in parts that can be read separately.
abstract interface class PartedBook implements Book {
  /// the parts in reading order
  Future<List<BookPart>> parts();
}
