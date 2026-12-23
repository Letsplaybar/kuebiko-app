import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show LibraryAuthor;

import '../../widget/series/loaded_picture.dart';

/// The initials of a name, for the circle in place of a picture.
String initialsOf(String? name) {
  final parts = (name ?? '').split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.characters.first;
  return parts.length == 1 ? first.toUpperCase() : (first + parts.last.characters.first).toUpperCase();
}

/// The picture of an author, if AniList has one, otherwise the initials.
class AuthorPicture extends StatelessWidget {
  const AuthorPicture({super.key, required this.author, required this.size});

  final LibraryAuthor author;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials = CircleAvatar(
      radius: size / 2,
      backgroundColor: scheme.secondaryContainer,
      foregroundColor: scheme.onSecondaryContainer,
      child: author.name == null
          ? Icon(Icons.help_outline, size: size / 2)
          : Text(initialsOf(author.name), style: TextStyle(fontSize: size * .36)),
    );
    if (!author.hasImage) return initials;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: LoadedPicture(owner: author, load: () => author.image(maxWidth: pixels), placeholder: initials),
      ),
    );
  }
}
