import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show MetadataProvider, SeriesSource, ServerSettings;

import '../../data/app_scope.dart';
import '../../l10n.dart';
import '../../widget/form/app_field.dart';
import 'settings_form.dart';
import 'server_form.dart';

class MetadataSettingsPage extends StatelessWidget {
  const MetadataSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => ServerForm(builder: (settings) => _MetadataForm(settings));
}

class _MetadataForm extends StatefulWidget {
  const _MetadataForm(this.settings);

  final ServerSettings settings;

  @override
  State<_MetadataForm> createState() => _MetadataFormState();
}

class _MetadataFormState extends State<_MetadataForm> {
  late final List<MetadataProvider> _providers = [...widget.settings.providerOrder ?? MetadataProvider.values];
  late final Set<SeriesSource> _sources = {...widget.settings.seriesSources ?? SeriesSource.values};

  /// The sources of series data in their order (#64): those that are on as saved, then the others.
  late final List<SeriesSource> _sourceOrder = [
    ...?widget.settings.seriesSources,
    for (final source in SeriesSource.values)
      if (!(widget.settings.seriesSources ?? const []).contains(source)) source,
  ];
  late bool _review = widget.settings.metadataReview ?? true;
  late double _threshold = (widget.settings.matchThreshold ?? .85).clamp(.5, 1);
  late String _anilist = widget.settings.anilistToken ?? '';
  late String _google = widget.settings.googleBooksKey ?? '';
  late String _anisearch = widget.settings.anisearchToken ?? '';

  static const _names = {
    MetadataProvider.anilist: 'AniList',
    MetadataProvider.googleBooks: 'Google Books',
    MetadataProvider.openlibrary: 'OpenLibrary',
  };

  static const _sourceNames = {
    SeriesSource.anilist: 'AniList',
    SeriesSource.mangabaka: 'MangaBaka',
    SeriesSource.anisearch: 'aniSearch',
  };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return SettingsForm(
      title: l.metadata,
      onSave: () => state.server!.getSettings().update(
        providerOrder: _providers,
        seriesSources: [for (final source in _sourceOrder) if (_sources.contains(source)) source],
        metadataReview: _review,
        matchThreshold: _threshold,
        anilistToken: _anilist,
        googleBooksKey: _google,
        anisearchToken: _anisearch,
      ),
      children: [
        Text(l.providerOrder, style: text.titleLarge),
        Text(l.providerOrderHint, style: text.bodySmall),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) => setState(() => _providers.insert(to, _providers.removeAt(from))),
          children: [
            for (final (index, provider) in _providers.indexed)
              Material(
                key: ValueKey(provider),
                color: Colors.transparent,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Text('${index + 1}', style: text.titleLarge),
                  title: Text(_names[provider]!),
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: Tooltip(
                      message: l.dragToMove,
                      child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.drag_indicator)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Divider(),
        Text(l.seriesSources, style: text.titleLarge),
        Text(l.seriesSourcesHint, style: text.bodySmall),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) => setState(() => _sourceOrder.insert(to, _sourceOrder.removeAt(from))),
          children: [
            for (final (index, source) in _sourceOrder.indexed)
              Material(
                key: ValueKey(source),
                color: Colors.transparent,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(_sourceNames[source]!),
                  value: _sources.contains(source),
                  onChanged: (on) => setState(() => on ? _sources.add(source) : _sources.remove(source)),
                  secondary: ReorderableDragStartListener(
                    index: index,
                    child: Tooltip(
                      message: l.dragToMove,
                      child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.drag_indicator)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.reviewMatches),
          subtitle: Text(l.reviewMatchesHint),
          value: _review,
          onChanged: (v) => setState(() => _review = v),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.matchThreshold((_threshold * 100).round()), style: text.titleSmall),
            Slider(
              value: _threshold,
              min: .5,
              max: 1,
              divisions: 10,
              label: '${(_threshold * 100).round()} %',
              onChanged: (v) => setState(() => _threshold = v),
            ),
          ],
        ),
        AppField(
          label: l.optional(l.anilistToken),
          initial: _anilist,
          secret: true,
          onChanged: (v) => _anilist = v.trim(),
        ),
        AppField(
          label: l.optional(l.googleBooksKey),
          initial: _google,
          secret: true,
          onChanged: (v) => _google = v.trim(),
        ),
        AppField(
          label: l.optional(l.anisearchToken),
          initial: _anisearch,
          secret: true,
          help: widget.settings.anisearchTokenInvalid == true ? l.anisearchTokenRefused : l.anisearchTokenHint,
          onChanged: (v) => _anisearch = v.trim(),
        ),
      ],
    );
  }
}
