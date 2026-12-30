import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import '../data/dairy.dart';
import 'edit_dairy.dart';
import 'issue_screen.dart';
import 'key_screen.dart';
import 'look.dart';

/// One dairy: what is known about them, and every licence they have held.
class DairyScreen extends ConsumerWidget {
  const DairyScreen(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dairy = ref.watch(adminProvider).register.find(code);

    // Gone, because it was deleted on this very page. Nothing to show and
    // nothing to say about it.
    if (dairy == null) {
      return Scaffold(
        appBar: AppBar(title: Text(code)),
        body: const Center(child: Text('This dairy is no longer in the register.')),
      );
    }

    final standing = dairy.standing();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('${dairy.name} · ${dairy.code}'),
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
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              StandingDot(standing.state, size: 12),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  standing.headline,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: standingColour(standing.state, scheme),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ButtonRow([
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => IssueScreen(renewing: dairy),
                ),
              ),
              icon: const Icon(Icons.autorenew),
              label: const Text('Renew'),
            ),
            if (dairy.current case final current?)
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => KeyScreen(
                      dairy: dairy,
                      issue: current,
                      heading: 'Send again',
                    ),
                  ),
                ),
                icon: const Icon(Icons.send_outlined),
                label: const Text('Send the key again'),
              ),
          ]),
          const SizedBox(height: 28),
          _details(context, dairy),
          const SizedBox(height: 28),
          Text(
            dairy.issues.isEmpty
                ? 'Nothing issued yet'
                : 'Licences issued (${dairy.issues.length})',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          for (final issue in dairy.issues.reversed)
            _issueRow(context, dairy, issue),
        ],
      ),
    );
  }

  Widget _details(BuildContext context, Dairy dairy) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _line(context, 'Code', dairy.code),
          _line(context, 'Phone', dairy.contact),
          _line(context, 'Village', dairy.village),
          _line(context, 'Paid in all', rupees.format(dairy.paidInAll)),
          _line(context, 'Notes', dairy.notes),
        ],
      ),
    ),
  );

  Widget _line(BuildContext context, String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }

  Widget _issueRow(BuildContext context, Dairy dairy, Issue issue) {
    final superseded = issue != dairy.current;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        '${dayMonthYear.format(issue.issuedAt)} → '
        '${dayMonthYear.format(issue.expiresAt)}',
        style: TextStyle(
          decoration: superseded ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Text(
        [
          if (issue.amountPaid > 0) rupees.format(issue.amountPaid),
          if (issue.centres > 0) '${issue.centres} centres',
          if (issue.reference.isNotEmpty) issue.reference,
          // Said plainly, because an old key still verifies: a dairy that
          // pastes one is not shown an error, just an earlier expiry.
          if (superseded) 'replaced by a later licence',
        ].join(' · '),
      ),
      trailing: IconButton(
        tooltip: 'Show this key',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => KeyScreen(
              dairy: dairy,
              issue: issue,
              heading: 'Licence of ${dayMonthYear.format(issue.issuedAt)}',
            ),
          ),
        ),
        icon: const Icon(Icons.key_outlined),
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
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (!(sure ?? false)) return;

    await ref.read(adminProvider.notifier).removeDairy(dairy.code);

    if (context.mounted) Navigator.of(context).pop();
  }
}
