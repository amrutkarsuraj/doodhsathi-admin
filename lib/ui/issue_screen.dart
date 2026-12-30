import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import '../data/dairy.dart';
import '../data/issuing.dart';
import 'key_screen.dart';
import 'look.dart';

/// The form that issues a licence.
///
/// The same form for a new dairy and for a renewal. [renewing] fills it in
/// from what is already known, which is most of it.
class IssueScreen extends ConsumerStatefulWidget {
  const IssueScreen({super.key, this.renewing});

  final Dairy? renewing;

  @override
  ConsumerState<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends ConsumerState<IssueScreen> {
  late final TextEditingController _code;
  late final TextEditingController _name;
  late final TextEditingController _contact;
  late final TextEditingController _village;
  late final TextEditingController _notes;
  final _months = TextEditingController(text: '12');
  final _days = TextEditingController(text: '0');
  final _centres = TextEditingController(text: '0');
  final _paid = TextEditingController(text: '0');
  final _reference = TextEditingController();

  String? _complaint;
  bool _busy = false;

  bool get _renewal => widget.renewing != null;

  @override
  void initState() {
    super.initState();

    final held = widget.renewing;

    _code = TextEditingController(
      text: held?.code ??
          ref.read(adminProvider).register.suggestNextCode(),
    );
    _name = TextEditingController(text: held?.name ?? '');
    _contact = TextEditingController(text: held?.contact ?? '');
    _village = TextEditingController(text: held?.village ?? '');
    _notes = TextEditingController(text: held?.notes ?? '');

    // A renewal usually buys the same as last time, so the last licence is
    // what the form starts from rather than the defaults.
    final last = held?.current;

    if (last != null) {
      _centres.text = '${last.centres}';
      _paid.text = '${last.amountPaid}';
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _code, _name, _contact, _village, _notes,
      _months, _days, _centres, _paid, _reference,
    ]) {
      controller.dispose();
    }

    super.dispose();
  }

  Future<void> _issue() async {
    setState(() {
      _busy = true;
      _complaint = null;
    });

    final outcome = await ref.read(adminProvider.notifier).issue(
      IssueRequest(
        code: _code.text,
        name: _name.text,
        contact: _contact.text,
        village: _village.text,
        notes: _notes.text,
        months: int.tryParse(_months.text.trim()) ?? 0,
        days: int.tryParse(_days.text.trim()) ?? 0,
        centres: int.tryParse(_centres.text.trim()) ?? 0,
        amountPaid: int.tryParse(_paid.text.trim()) ?? 0,
        reference: _reference.text,
      ),
    );

    if (!mounted) return;

    if (!outcome.ok) {
      setState(() {
        _busy = false;
        _complaint = outcome.complaint;
      });

      return;
    }

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => KeyScreen(
          dairy: outcome.dairy!,
          issue: outcome.dairy!.issues.last,
          heading: _renewal ? 'Licence renewed' : 'Licence issued',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = ref.watch(adminProvider).readyToIssue;

    return Scaffold(
      appBar: AppBar(
        title: Text(_renewal ? 'Renew ${widget.renewing!.code}' : 'New licence'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (!ready) ...[
            const Trouble(
              'No signing key is set up on this machine, so nothing can be '
              'issued. Set one up first, under Signing key.',
            ),
            const SizedBox(height: 16),
          ],
          if (_complaint != null) ...[
            Trouble(_complaint!),
            const SizedBox(height: 16),
          ],
          Text('The dairy', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              Field(
                label: 'Dairy code',
                controller: _code,
                width: 180,
                capitals: true,
                // A dairy's code is stamped on every record it has ever
                // made. Changing it here would not rename those; it would
                // quietly start a second dairy.
                readOnly: _renewal,
                help: _renewal
                    ? 'A dairy keeps its code'
                    : 'Capitals, like D001',
              ),
              Field(label: 'Dairy name', controller: _name, width: 320),
              Field(
                label: 'Phone',
                controller: _contact,
                width: 200,
                keyboard: TextInputType.phone,
              ),
              Field(label: 'Village', controller: _village, width: 220),
            ],
          ),
          const SizedBox(height: 16),
          Field(label: 'Notes', controller: _notes, lines: 2),
          const SizedBox(height: 28),
          Text('The licence', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              Field(
                label: 'Months',
                controller: _months,
                width: 140,
                keyboard: TextInputType.number,
              ),
              Field(
                label: 'Extra days',
                controller: _days,
                width: 140,
                keyboard: TextInputType.number,
                help: 'For a trial',
              ),
              Field(
                label: 'Centres paid for',
                controller: _centres,
                width: 180,
                keyboard: TextInputType.number,
                help: '0 means no limit',
              ),
              Field(
                label: 'Paid (₹)',
                controller: _paid,
                width: 160,
                keyboard: TextInputType.number,
              ),
              Field(
                label: 'Invoice / receipt',
                controller: _reference,
                width: 240,
                help: 'For your records. Never sent.',
              ),
            ],
          ),
          const SizedBox(height: 28),
          ButtonRow([
            FilledButton.icon(
              onPressed: _busy || !ready ? null : _issue,
              icon: const Icon(Icons.key_outlined),
              label: Text(_renewal ? 'Renew and make key' : 'Issue and make key'),
            ),
            TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ]),
        ],
      ),
    );
  }
}
