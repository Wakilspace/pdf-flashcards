import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Asks before something is deleted. Returns true only if the person agrees.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String body,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: _titleStyle),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;

/// A small form. Returns the trimmed values, or null if cancelled.
Future<List<String>?> showTextForm(
  BuildContext context, {
  required String title,
  required List<({String label, String initial, int lines})> fields,
}) => showDialog<List<String>>(
  context: context,
  builder: (context) => _TextForm(title: title, fields: fields),
);

const _titleStyle = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);

class _TextForm extends StatefulWidget {
  const _TextForm({required this.title, required this.fields});

  final String title;
  final List<({String label, String initial, int lines})> fields;

  @override
  State<_TextForm> createState() => _TextFormState();
}

class _TextFormState extends State<_TextForm> {
  final _form = GlobalKey<FormState>();
  late final _controllers = [
    for (final field in widget.fields)
      TextEditingController(text: field.initial),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, [for (final c in _controllers) c.text.trim()]);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title, style: _titleStyle),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, field) in widget.fields.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextFormField(
                    controller: _controllers[i],
                    autofocus: i == 0,
                    minLines: field.lines,
                    maxLines: field.lines,
                    decoration: InputDecoration(labelText: field.label),
                    onFieldSubmitted: field.lines == 1 ? (_) => _save() : null,
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'This can\'t be empty'
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}
