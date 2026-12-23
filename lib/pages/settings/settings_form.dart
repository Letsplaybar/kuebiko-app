import 'package:material_ui/material_ui.dart';

import '../../l10n.dart';
import '../../widget/common/feedback.dart';
import '../../widget/common/busy_button.dart';
import '../../widget/form/field_column.dart';
import '../admin/admin_page.dart';

/// A form below the settings with a button to save.
class SettingsForm extends StatefulWidget {
  const SettingsForm({super.key, required this.title, required this.children, required this.onSave, this.saved});

  final String title;
  final List<Widget> children;
  final Future<void> Function() onSave;
  final String? saved;

  @override
  State<SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<SettingsForm> {
  final _form = GlobalKey<FormState>();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await attempt(context, widget.onSave, done: widget.saved ?? context.l10n.saved);
  }

  @override
  Widget build(BuildContext context) => AdminPage(
    title: widget.title,
    backTo: ('/settings', context.l10n.settings),
    maxWidth: 600,
    children: [
      Form(
        key: _form,
        child: FieldColumn(
          children: [
            ...widget.children,
            Align(
              alignment: Alignment.centerLeft,
              child: BusyButton(onPressed: _save, label: context.l10n.save),
            ),
          ],
        ),
      ),
    ],
  );
}
