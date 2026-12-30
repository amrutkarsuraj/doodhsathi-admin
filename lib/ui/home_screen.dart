import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import '../data/dairy.dart';
import 'dairy_screen.dart';
import 'issue_screen.dart';
import 'look.dart';
import 'setup_screen.dart';

/// The register: who is due for renewal, then everybody.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminProvider);

    if (!state.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final due = state.register.dueForRenewal();
    final all = _matching(state.register.dairies);

    return Scaffold(
      appBar: AppBar(
        title: const Text('DoodhSathi licences'),
        actions: [
          if (!state.readyToIssue)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _openSetup,
                icon: const Icon(Icons.warning_amber_rounded),
                label: const Text('No signing key'),
              ),
            ),
          IconButton(
            tooltip: 'Signing key',
            onPressed: _openSetup,
            icon: const Icon(Icons.vpn_key_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const IssueScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('New licence'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 96),
        children: [
          if (state.trouble != null) ...[
            Trouble(state.trouble!),
            const SizedBox(height: 16),
          ],
          _summary(state.register.dairies, due),
          const SizedBox(height: 20),
          if (due.isNotEmpty) ...[
            Text(
              'Due for renewal',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            for (final dairy in due) _row(dairy),
            const SizedBox(height: 28),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  'Every dairy (${state.register.dairies.length})',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              SizedBox(
                width: 240,
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search name, code, village',
                    prefixIcon: Icon(Icons.search, size: 18),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (state.register.dairies.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'Nothing issued yet. New licence starts the first one.',
              ),
            )
          else if (all.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text('No dairy matches that.'),
            )
          else
            for (final dairy in all) _row(dairy),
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

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _tile('Dairies', '${dairies.length}'),
        _tile('Due for renewal', '${due.length}'),
        _tile('Already expired', '$expired'),
        _tile('Taken in all', rupees.format(paid)),
      ],
    );
  }

  Widget _tile(String label, String value) => Card(
    child: Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
        ],
      ),
    ),
  );

  Widget _row(Dairy dairy) {
    final standing = dairy.standing();

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: StandingDot(standing.state),
      title: Text('${dairy.name}  ·  ${dairy.code}'),
      subtitle: Text(
        [
          standingShort(standing),
          if (dairy.village.isNotEmpty) dairy.village,
          if (dairy.contact.isNotEmpty) dairy.contact,
        ].join('  ·  '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DairyScreen(dairy.code)),
      ),
    );
  }

  void _openSetup() => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const SetupScreen()),
  );
}
