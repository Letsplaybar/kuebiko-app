import 'package:material_ui/material_ui.dart';

import '../../data/models/book.dart';
import '../../l10n.dart';
import '../../services/reader/next_volume.dart';
import '../cover/cover.dart';

/// Shown after the last page (#40): the next volume of the series with "Read on", or the way back to the series
/// or the book. Nothing changes without a tap.
class EndOfVolume extends StatelessWidget {
  const EndOfVolume({
    super.key,
    required this.next,
    required this.ink,
    required this.onReadOn,
    this.onSeries,
    this.onBook,
    this.onBack,
  });

  /// `null` while it is still being looked for.
  final NextVolume? next;
  final Color ink;
  final ValueChanged<Book> onReadOn;

  /// Only for a book of a series.
  final VoidCallback? onSeries;

  /// For a book without a series.
  final VoidCallback? onBook;

  /// Back to the last page; not where the offer stands at the end of the scrolled content.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final following = next?.book;
    final missing = next?.missing;
    final text = TextStyle(color: ink);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.endOfVolume, style: theme.textTheme.titleLarge?.copyWith(color: ink)),
              const SizedBox(height: 20),
              if (next == null && onSeries != null)
                const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())
              else if (following != null) ...[
                Text(l.upNext, style: theme.textTheme.labelLarge?.copyWith(color: ink.withValues(alpha: .7))),
                const SizedBox(height: 12),
                SizedBox(width: 140, child: Cover(book: following)),
                const SizedBox(height: 12),
                Text(
                  following.source.name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(color: ink),
                ),
                if (following.number case final number?)
                  Text('${l.volumeSingle} ${volumeNumber(number, language)}', style: text),
                if (missing != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.info_outline, size: 18, color: ink),
                      const SizedBox(width: 6),
                      Flexible(child: Text(l.volumeMissing(volumeNumber(missing, language)), style: text)),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => onReadOn(following),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: Text(l.readOn),
                ),
              ] else if (onSeries != null)
                Text(l.lastVolume, textAlign: TextAlign.center, style: text),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  if (onSeries != null) TextButton(onPressed: onSeries, child: Text(l.toSeries)),
                  if (onBook != null) TextButton(onPressed: onBook, child: Text(l.toBook)),
                  if (onBack != null) TextButton(onPressed: onBack, child: Text(l.backToLastPage)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
