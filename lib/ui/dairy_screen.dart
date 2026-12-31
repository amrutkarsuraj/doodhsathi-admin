import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import '../data/dairy.dart';
import 'edit_dairy.dart';
import 'nav.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets.dart';

/// One dairy: what is known about them, and every licence they have held.
class DairyScreen extends ConsumerWidget {
  const DairyScreen(this.code, {super.key, required this.nav});

  final String code;
  final Nav nav;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dairy = ref.watch(adminProvider).register.find(code);

    // Gone, because it was removed on this very page.
    if (dairy == null) {
      return Column(
        children: [
          PaneHeader(title: code, onBack: nav.back),
          const Expanded(
            child: Nothing(
              icon: Icons.person_off_outlined,
              title: 'This dairy is no longer in the register',
              line: 'Their record was removed. The licence on their own '
                  'machine carries on working either way — it is checked '
                  'there, not here.',
            ),
          ),
        ],
      );
    }

    final standing = dairy.standing();

    return Column(
      children: [
        PaneHeader(
          title: dairy.name,
          note: '${dairy.code}'
              '${dairy.village.isEmpty ? '' : '  ·  ${dairy.village}'}',
          onBack: nav.back,
          actions: [
            IconButton(
              tooltip: 'Correct these details',
              onPressed: () => EditDairy.show(context, dairy),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Remove from the register',
              onPressed: () => _confirmRemove(context, ref, dairy),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Gap.l),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Gap.l),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusChip(standing, long: true),
                            if (standing.detail.isNotEmpty) ...[
                              const SizedBox(height: Gap.s + 4),
                              Text(
                                standing.detail,
                                style: const TextStyle(height: 1.45),
                              ),
                            ],
                            const SizedBox(height: Gap.m),
                            ButtonRow([
                              FilledButton.icon(
                                onPressed: () =>
                                    nav.openIssue(renewing: dairy),
                                icon: const Icon(Icons.autorenew, size: 19),
                                label: const Text('Renew'),
                              ),
                              if (dairy.current case final current?)
                                OutlinedButton.icon(
                                  onPressed: () => nav.openKey(
                                    dairy,
                                    current,
                                    heading: 'Send again',
                                  ),
                                  icon: const Icon(
                                    Icons.send_outlined,
                                    size: 19,
                                  ),
                                  label: const Text('Send the key again'),
                                ),
                            ]),
                          ],
                        ),
                      ),
                      const SizedBox(width: Gap.l),
                      SizedBox(
                        width: 220,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DetailLine('Code', dairy.code),
                            DetailLine('Phone', dairy.contact),
                            DetailLine('Village', dairy.village),
                            DetailLine(
                              'Paid in all',
                              rupees.format(dairy.paidInAll),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (dairy.notes.trim().isNotEmpty) ...[
                const SizedBox(height: Gap.l),
                const SectionHeading('Notes'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(Gap.m),
                    child: SelectableText(dairy.notes),
                  ),
                ),
              ],
              const SizedBox(height: Gap.l),
              SectionHeading(
                dairy.issues.isEmpty
                    ? 'Licences'
                    : 'Licences issued (${dairy.issues.length})',
                note: dairy.issues.length > 1
                    ? 'Newest first. The key text of each is kept, so any of '
                          'them can be sent again.'
                    : null,
              ),
              if (dairy.issues.isEmpty)
                const Nothing(
                  icon: Icons.key_off_outlined,
                  title: 'Nothing issued yet',
                  line: 'This dairy is in the register but has never been '
                      'sent a licence.',
                )
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (index, issue)
                          in dairy.issues.reversed.indexed)
                        _issueRow(
                          context,
                          dairy,
                          issue,
                          last: index == dairy.issues.length - 1,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _issueRow(
    BuildContext context,
    Dairy dairy,
    Issue issue, {
    required bool last,
  }) {
    final superseded = issue != dairy.current;

    return Container(
      decoration: BoxDecoration(
        border:
            last ? null : const Border(bottom: BorderSide(color: Brand.line)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: Gap.m,
        vertical: Gap.s + 4,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${dayMonthYear.format(issue.issuedAt)}  →  '
                  '${dayMonthYear.format(issue.expiresAt)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: superseded ? Brand.inkSoft : Brand.ink,
                    decoration:
                        superseded ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (superseded)
                  Text(
                    'replaced by a later licence',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              issue.centres == 0 ? 'No centre limit' : '${issue.centres} centres',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              issue.reference.isEmpty ? '—' : issue.reference,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              issue.amountPaid == 0 ? '—' : rupees.format(issue.amountPaid),
              textAlign: TextAlign.right,
            ),
          ),
          SizedBox(
            width: 44,
            child: IconButton(
              tooltip: 'Show this key',
              onPressed: () => nav.openKey(
                dairy,
                issue,
                heading: 'Licence of ${dayMonthYear.format(issue.issuedAt)}',
              ),
              icon: const Icon(Icons.key_outlined, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    Dairy dairy,
  ) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${dairy.name}?'),
        content: Text(
          'Their ${dairy.issues.length == 1 ? 'licence' : 'licences'} and '
          'everything recorded about them goes with them, this copy of '
          'their key included. The licence on their machine carries on '
          'working either way — it is checked there, not here.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Brand.danger),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (!(sure ?? false)) return;

    await ref.read(adminProvider.notifier).removeDairy(dairy.code);

    nav.back();
  }
}
