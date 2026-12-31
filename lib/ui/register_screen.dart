import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import '../data/dairy.dart';
import 'nav.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets.dart';

/// Every dairy, as a table; or only the ones due for renewal.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, required this.nav, this.onlyDue = false});

  final Nav nav;
  final bool onlyDue;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final register = ref.watch(adminProvider).register;

    final due = register.dueForRenewal();
    final shown = _matching(widget.onlyDue ? due : register.dairies);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true):
            _searchFocus.requestFocus,
      },
      child: Column(
        children: [
          PaneHeader(
            title: widget.onlyDue ? 'Due for renewal' : 'Register',
            note: widget.onlyDue
                ? 'Soonest to run out first. Begins 30 days before a licence ends.'
                : '${register.dairies.length} '
                      '${register.dairies.length == 1 ? 'dairy' : 'dairies'}',
            actions: [
              SizedBox(
                width: 260,
                child: TextField(
                  controller: _search,
                  focusNode: _searchFocus,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search name, code, village  (⌘F)',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () => setState(_search.clear),
                          ),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(Gap.l),
              children: [
                if (!widget.onlyDue) ...[
                  _summary(register.dairies, due),
                  const SizedBox(height: Gap.l),
                ],
                if (register.dairies.isEmpty)
                  Nothing(
                    icon: Icons.inbox_outlined,
                    title: 'No dairy has been issued a licence yet',
                    line: 'The first one starts the register. Everything you '
                        'record about a dairy is kept here, including the exact '
                        'key they were sent.',
                    action: FilledButton.icon(
                      onPressed: () => widget.nav.openIssue(),
                      icon: const Icon(Icons.add, size: 19),
                      label: const Text('Issue the first licence'),
                    ),
                  )
                else if (widget.onlyDue && due.isEmpty)
                  const Nothing(
                    icon: Icons.check_circle_outline,
                    title: 'Nobody is due',
                    line: 'Every dairy has more than 30 days left. This page '
                        'fills up on its own as licences come up for renewal.',
                  )
                else if (shown.isEmpty)
                  Nothing(
                    icon: Icons.search_off_outlined,
                    title: 'No dairy matches that',
                    line: '"${_search.text.trim()}" found nothing in the '
                        'names, codes or villages.',
                  )
                else
                  _table(shown),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Dairy> _matching(List<Dairy> dairies) {
    final wanted = _search.text.trim().toLowerCase();

    if (wanted.isEmpty) return dairies;

    return [
      for (final dairy in dairies)
        if ('${dairy.code} ${dairy.name} ${dairy.village}'
            .toLowerCase()
            .contains(wanted))
          dairy,
    ];
  }

  Widget _summary(List<Dairy> dairies, List<Dairy> due) {
    final expired = [
      for (final dairy in dairies)
        if (dairy.standing().state == LicenceState.expired) dairy,
    ].length;

    final paid = dairies.fold(0, (sum, dairy) => sum + dairy.paidInAll);

    return Row(
      children: [
        Expanded(
          child: StatTile(
            label: 'Dairies',
            value: '${dairies.length}',
            icon: Icons.storefront_outlined,
          ),
        ),
        const SizedBox(width: Gap.m),
        Expanded(
          child: StatTile(
            label: 'Due for renewal',
            value: '${due.length}',
            icon: Icons.alarm_outlined,
            tone: due.isEmpty ? null : Brand.warning,
          ),
        ),
        const SizedBox(width: Gap.m),
        Expanded(
          child: StatTile(
            label: 'Already expired',
            value: '$expired',
            icon: Icons.error_outline,
            tone: expired == 0 ? null : Brand.danger,
          ),
        ),
        const SizedBox(width: Gap.m),
        Expanded(
          child: StatTile(
            label: 'Taken in all',
            value: rupees.format(paid),
            icon: Icons.currency_rupee,
          ),
        ),
      ],
    );
  }

  Widget _table(List<Dairy> dairies) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        Container(
          color: Brand.background,
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.m,
            vertical: Gap.s + 2,
          ),
          child: Row(
            children: [
              _head('Dairy', flex: 3),
              _head('Village', flex: 2),
              _head('Phone', flex: 2),
              _head('Expires', flex: 2),
              _head('Paid', flex: 2, right: true),
              const SizedBox(width: 28),
            ],
          ),
        ),
        for (final (index, dairy) in dairies.indexed)
          _row(dairy, last: index == dairies.length - 1),
      ],
    ),
  );

  Widget _head(String text, {int flex = 1, bool right = false}) => Expanded(
    flex: flex,
    child: Text(
      text,
      textAlign: right ? TextAlign.right : TextAlign.left,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 11.5),
    ),
  );

  Widget _row(Dairy dairy, {required bool last}) {
    final standing = dairy.standing();

    return InkWell(
      onTap: () => widget.nav.openDairy(dairy.code),
      child: Container(
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: Brand.line)),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.m,
          vertical: Gap.s + 4,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 30,
                    decoration: BoxDecoration(
                      color: standingColour(standing.state),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: Gap.s + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dairy.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          dairy.code,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                dairy.village.isEmpty ? '—' : dairy.village,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                dairy.contact.isEmpty ? '—' : dairy.contact,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: StatusChip(standing),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                rupees.format(dairy.paidInAll),
                textAlign: TextAlign.right,
              ),
            ),
            const SizedBox(
              width: 28,
              child: Icon(Icons.chevron_right, size: 18, color: Brand.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}
