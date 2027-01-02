import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/models/book.dart';
import '../../l10n.dart';
import '../../theme/dimens.dart';
import '../../services/ebook/book_part.dart';
import '../../widget/common/loaded.dart';
import '../../data/app_state.dart';

/// Parts of a book that are published and read on their own.
class BookParts extends StatelessWidget {
  const BookParts({super.key, required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final AppState state = GetIt.instance<AppState>();
    final l = context.l10n;
    final gutter = Dimens.gutter(context);
    final locale = Localizations.localeOf(context).toString();
    return Loaded(
      load: () => state.partsOf(book),
      builder: (context, parts, _) => parts.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: EdgeInsets.symmetric(horizontal: gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.parts, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  for (final part in parts)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Text('${(part.source as BookPart).number}'),
                      title: Text(part.name),
                      subtitle: switch ((part.source as BookPart).releaseDate) {
                        final date? => Text(DateFormat.yMd(locale).format(date)),
                        null => null,
                      },
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/book/${part.id}'),
                    ),
                ],
              ),
            ),
    );
  }
}
