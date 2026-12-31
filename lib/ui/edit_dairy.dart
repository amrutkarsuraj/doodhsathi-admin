import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import '../data/dairy.dart';
import 'theme.dart';
import 'widgets.dart';

/// Correcting what is known about a dairy, without issuing anything.
///
/// A phone number changes, a name was taken down wrong, a note needs adding.
/// None of that should mean sending a dairy a new licence, which is what
/// the issue form would do.
class EditDairy extends ConsumerStatefulWidget {
  const EditDairy(this.dairy, {super.key});

  final Dairy dairy;

  static Future<void> show(BuildContext context, Dairy dairy) =>
      showDialog(context: context, builder: (_) => EditDairy(dairy));

  @override
  ConsumerState<EditDairy> createState() => _EditDairyState();
}

class _EditDairyState extends ConsumerState<EditDairy> {
  late final _name = TextEditingController(text: widget.dairy.name);
  late final _contact = TextEditingController(text: widget.dairy.contact);
  late final _village = TextEditingController(text: widget.dairy.village);
  late final _notes = TextEditingController(text: widget.dairy.notes);

  String? _complaint;
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in [_name, _contact, _village, _notes]) {
      controller.dispose();
    }

    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _complaint = null;
    });

    final complaint = await ref.read(adminProvider.notifier).saveDairy(
      widget.dairy.with_(
        name: _name.text.trim(),
        contact: _contact.text.trim(),
        village: _village.text.trim(),
        notes: _notes.text.trim(),
      ),
      isNew: false,
    );

    if (!mounted) return;

    if (complaint != null) {
      setState(() {
        _busy = false;
        _complaint = complaint;
      });

      return;
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${widget.dairy.code} details'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_complaint != null) ...[
              Trouble(_complaint!),
              const SizedBox(height: Gap.m),
            ],
            Field(label: 'Dairy name', controller: _name),
            const SizedBox(height: Gap.m),
            Field(label: 'Phone', controller: _contact),
            const SizedBox(height: Gap.m),
            Field(label: 'Village', controller: _village),
            const SizedBox(height: Gap.m),
            Field(label: 'Notes', controller: _notes, lines: 3),
            const SizedBox(height: Gap.s),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'The code is not changed here. Every record this dairy has '
                'ever made is stamped with it.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('Save'),
      ),
    ],
  );
}
