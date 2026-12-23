import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../theme/kuebiko_colors.dart';
import 'terms_page.dart';

/// What tells genres and tags apart, like the server: lower case, words separated by one space (#55).
String termKey(String name) =>
    name.split(RegExp(r'[\s_-]+')).where((part) => part.isNotEmpty).map((part) => part.toLowerCase()).join(' ');

/// Genres or tags as links to the works of the library that have them (#55).
class TermLinks extends StatelessWidget {
  const TermLinks({super.key, required this.library, required this.names, this.tags = false});

  final int library;
  final List<String> names;
  final bool tags;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall?.copyWith(
      color: KuebikoColors.of(context).accentText,
      decoration: TextDecoration.underline,
    );
    return Wrap(
      spacing: 4,
      children: [
        for (final (index, name) in names.indexed)
          InkWell(
            onTap: () => context.go(
              tags ? termsPath(library, tags: [termKey(name)]) : termsPath(library, genres: [termKey(name)]),
            ),
            child: Text(index < names.length - 1 ? '$name,' : name, style: style),
          ),
      ],
    );
  }
}
