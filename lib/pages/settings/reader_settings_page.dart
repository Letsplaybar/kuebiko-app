import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../cache/storage.dart';
import '../../l10n.dart';
import '../../services/reader/reader_cache.dart';
import '../../widget/common/feedback.dart';
import '../admin/admin_page.dart';

/// Fonts and the cache of the page layout.
class ReaderSettingsPage extends StatefulWidget {
  const ReaderSettingsPage({super.key});

  @override
  State<ReaderSettingsPage> createState() => _ReaderSettingsPageState();
}

class _ReaderSettingsPageState extends State<ReaderSettingsPage> {
  List<String> _found = [];

  void _search(String text) => setState(() {
    final needle = text.trim().toLowerCase();
    _found = needle.length < 2
        ? []
        : GoogleFonts.asMap().keys.where((font) => font.toLowerCase().contains(needle)).take(30).toList();
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    void size(double value) => setState(() => settings.fontSize = value.clamp(8, 40).toDouble());

    return AdminPage(
      title: l.reader,
      backTo: ('/settings', l.settings),
      maxWidth: 600,
      children: [
        Text(l.fontSize, style: text.titleLarge),
        Row(
          children: [
            IconButton(
              tooltip: l.smaller,
              icon: const Icon(Icons.text_decrease),
              onPressed: () => size(settings.fontSize - 1),
            ),
            Expanded(
              child: Slider(
                value: settings.fontSize.clamp(8, 40),
                min: 8,
                max: 40,
                label: settings.fontSize.toStringAsFixed(1),
                onChanged: size,
              ),
            ),
            IconButton(
              tooltip: l.larger,
              icon: const Icon(Icons.text_increase),
              onPressed: () => size(settings.fontSize + 1),
            ),
            SizedBox(width: 44, child: Text(settings.fontSize.toStringAsFixed(1), textAlign: TextAlign.end)),
          ],
        ),
        const SizedBox(height: 20),
        Text(l.fontFamily, style: text.titleLarge),
        const SizedBox(height: 4),
        Text(l.selectedFontFamily(settings.fontFamily), style: text.bodyMedium),
        const SizedBox(height: 12),
        TextField(
          onChanged: _search,
          decoration: InputDecoration(
            labelText: l.searchFont,
            helperText: l.searchFontHint,
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        for (final font in _found)
          ListTile(
            title: Text(font),
            trailing: font == settings.fontFamily ? const Icon(Icons.check) : null,
            onTap: () => setState(() {
              GoogleFonts.getFont(font); // loads it
              settings.fontFamily = font;
            }),
          ),
        const SizedBox(height: 24),
        Text(l.preview, style: text.titleLarge),
        const SizedBox(height: 8),
        Text(
          l.previewText,
          style: text.bodyMedium?.copyWith(fontSize: settings.fontSize, fontFamily: settings.fontFamily, height: 1.5),
        ),
        const SizedBox(height: 28),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () =>
                attempt(context, GetIt.instance.get<ReaderCacheService>().clear, done: l.renderCacheCleared),
            child: Text(l.clearRenderCache),
          ),
        ),
      ],
    );
  }
}
