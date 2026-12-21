import '../../data/models/book.dart';

/// What comes after a volume of a series (#40).
class NextVolume {
  const NextVolume({this.book, this.missing});

  /// `null` after the last volume.
  final Book? book;

  /// The number of a volume that is not there between the one read and [book], like 5 between 4 and 6.
  final int? missing;
}

/// The volume after [current] in [volumes], which come in the order of their numbers. Numbers are part of the
/// details, so only the volumes looked at are asked for them with [details]. Another edition with the same
/// number is skipped; 4,5 follows 4.
Future<NextVolume> findNextVolume(
  Book current,
  List<Book> volumes,
  Future<void> Function(Book book) details,
) async {
  final index = volumes.indexWhere((book) => book.id == current.id);
  if (index < 0) return const NextVolume();
  final number = current.number;
  for (final candidate in volumes.skip(index + 1)) {
    await details(candidate).catchError((_) {});
    final next = candidate.number;
    if (number != null && next != null && next <= number) continue;
    final expected = number == null ? null : number.floor() + 1;
    return NextVolume(
      book: candidate,
      missing: expected != null && next != null && next >= expected + 1 ? expected : null,
    );
  }
  return const NextVolume();
}

/// The number as it is written: 4 and 4,5, not 4.0.
String volumeNumber(num number, String language) {
  final text = number == number.roundToDouble() ? '${number.round()}' : '$number';
  return language == 'de' ? text.replaceAll('.', ',') : text;
}
