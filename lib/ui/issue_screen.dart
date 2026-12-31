import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import '../data/dairy.dart';
import '../data/issuing.dart';
import 'nav.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets.dart';

/// The form that issues a licence.
///
/// The same form for a new dairy and for a renewal. [renewing] fills it in
/// from what is already known, which is most of it.
class IssueScreen extends ConsumerStatefulWidget {
  const IssueScreen({super.key, required this.nav, this.renewing});

  final Nav nav;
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

  final _nameFocus = FocusNode();

  String? _complaint;
  bool _busy = false;

  bool get _renewal => widget.renewing != null;

  @override
  void initState() {
    super.initState();

    final held = widget.renewing;

    _code = TextEditingController(
      text: held?.code ?? ref.read(adminProvider).register.suggestNextCode(),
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

    _nameFocus.dispose();

    super.dispose();
  }

  /// What the dairy will be told, worked out as the form is typed into.
  String get _runsFor {
    final months = int.tryParse(_months.text.trim()) ?? 0;
    final days = int.tryParse(_days.text.trim()) ?? 0;

    if (months <= 0 && days <= 0) return 'Say how long it runs for';

    final until = expiryFrom(DateTime.now(), months: months, days: days);

    return 'Runs until ${dayMonthYear.format(until)}';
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

    widget.nav.openKey(
      outcome.dairy!,
      outcome.dairy!.issues.last,
      heading: _renewal ? 'Licence renewed' : 'Licence issued',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = ref.watch(adminProvider).readyToIssue;

    return Column(
      children: [
        PaneHeader(
          title: _renewal
              ? 'Renew ${widget.renewing!.name}'
              : 'New licence',
          note: _renewal
              ? 'Adds another licence to ${widget.renewing!.code}. The one '
                    'they hold now is kept.'
              : 'The dairy is written into the register as the key is made.',
          onBack: widget.nav.back,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Gap.l),
            children: [
              if (!ready) ...[
                const Trouble(
                  'No signing key is set up on this machine, so nothing can '
                  'be issued. Open Signing key in the sidebar first.',
                ),
                const SizedBox(height: Gap.m),
              ],
              if (_complaint != null) ...[
                Trouble(_complaint!),
                const SizedBox(height: Gap.m),
              ],
              const SectionHeading(
                'The dairy',
                note: 'Phone, village and notes are for your records. They '
                    'are never sent.',
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Gap.l),
                  child: Column(
                    children: [
                      Wrap(
                        spacing: Gap.m,
                        runSpacing: Gap.m,
                        children: [
                          Field(
                            label: 'Dairy code',
                            controller: _code,
                            width: 170,
                            capitals: true,
                            // A dairy's code is stamped on every record it has
                            // ever made. Changing it here would not rename
                            // those; it would quietly start a second dairy.
                            readOnly: _renewal,
                            help: _renewal
                                ? 'A dairy keeps its code'
                                : 'Capitals, like D001',
                          ),
                          Field(
                            label: 'Dairy name',
                            controller: _name,
                            focus: _nameFocus,
                            width: 300,
                            help: 'What they will see on their own licence',
                          ),
                          Field(
                            label: 'Phone',
                            controller: _contact,
                            width: 180,
                            keyboard: TextInputType.phone,
                          ),
                          Field(
                            label: 'Village',
                            controller: _village,
                            width: 200,
                          ),
                        ],
                      ),
                      const SizedBox(height: Gap.m),
                      Field(label: 'Notes', controller: _notes, lines: 2),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Gap.l),
              SectionHeading('The licence', note: _runsFor),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Gap.l),
                  child: Wrap(
                    spacing: Gap.m,
                    runSpacing: Gap.m,
                    children: [
                      Field(
                        label: 'Months',
                        controller: _months,
                        width: 130,
                        keyboard: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                      Field(
                        label: 'Extra days',
                        controller: _days,
                        width: 130,
                        keyboard: TextInputType.number,
                        help: 'For a trial',
                        onChanged: (_) => setState(() {}),
                      ),
                      Field(
                        label: 'Centres paid for',
                        controller: _centres,
                        width: 170,
                        keyboard: TextInputType.number,
                        help: '0 means no limit',
                      ),
                      Field(
                        label: 'Paid',
                        controller: _paid,
                        width: 150,
                        prefix: '₹ ',
                        keyboard: TextInputType.number,
                      ),
                      Field(
                        label: 'Invoice / receipt',
                        controller: _reference,
                        width: 220,
                        help: 'For your records. Never sent.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Gap.l),
              ButtonRow([
                FilledButton.icon(
                  onPressed: _busy || !ready ? null : _issue,
                  icon: const Icon(Icons.key_outlined, size: 19),
                  label: Text(
                    _renewal ? 'Renew and make key' : 'Issue and make key',
                  ),
                ),
                TextButton(
                  onPressed: _busy ? null : widget.nav.back,
                  child: const Text('Cancel'),
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}
