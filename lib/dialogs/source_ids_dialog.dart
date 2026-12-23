import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../data/models/series.dart';
import '../l10n.dart';
import '../theme/kuebiko_colors.dart';
import '../widget/common/feedback.dart';
import '../widget/common/busy_button.dart';
import '../widget/form/field_column.dart';

/// Admin: the ids of a series at AniList, MangaBaka and aniSearch (#29). A changed field is sent, an empty one
/// removes the match. The lock right in the field shows whether the id was set by hand; the server keeps those.
class SourceIdsDialog extends StatefulWidget {
  const SourceIdsDialog({super.key, required this.series, required this.details});

  final Series series;
  final api.SeriesDetails details;

  @override
  State<SourceIdsDialog> createState() => _SourceIdsDialogState();
}

class _SourceIdsDialogState extends State<SourceIdsDialog> {
  final _form = GlobalKey<FormState>();
  late final Map<String, String> _initial = {
    api.SeriesSourceIds.anilist: '${widget.details.anilist?.id ?? ''}',
    api.SeriesSourceIds.mangabaka: '${widget.details.mangabaka?.id ?? ''}',
    api.SeriesSourceIds.anisearch: '${widget.details.anisearch?.id ?? ''}',
  };
  late final Map<String, String> _values = {..._initial};

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final changed = {
      for (final MapEntry(:key, :value) in _values.entries)
        if (value != _initial[key]) key: int.tryParse(value),
    };
    if (changed.isEmpty) return Navigator.pop(context, false);
    final saved = await attempt(context, () => widget.series.source.setSourceIds(changed), done: context.l10n.saved);
    if (saved && mounted) Navigator.pop(context, true);
  }

  Widget _field(String key, String label, bool locked) {
    final l = context.l10n;
    final colors = KuebikoColors.of(context);
    return TextFormField(
      initialValue: _initial[key],
      keyboardType: TextInputType.number,
      validator: (v) => v == null || v.isEmpty || int.tryParse(v) != null ? null : l.idInvalid,
      onChanged: (v) => _values[key] = v.trim(),
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: Tooltip(
          message: locked ? l.sourceIdLocked : l.sourceIdAutomatic,
          child: Icon(locked ? Icons.lock : Icons.lock_open, color: locked ? colors.accentText : colors.muted),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final details = widget.details;
    return AlertDialog(
      title: Text(l.sourceIds),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: FieldColumn(
            children: [
              Text(l.sourceIdsHint, style: Theme.of(context).textTheme.bodySmall),
              _field(api.SeriesSourceIds.anilist, 'AniList', details.anilistLocked),
              _field(api.SeriesSourceIds.mangabaka, 'MangaBaka', details.mangabakaLocked),
              _field(api.SeriesSourceIds.anisearch, 'aniSearch', details.anisearchLocked),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        BusyButton(onPressed: _submit, label: l.save),
      ],
    );
  }
}
