import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import 'nav.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets.dart';

/// The signing key: making one, or taking the one you already have.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key, required this.nav});

  final Nav nav;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _pasted = TextEditingController();
  String? _complaint;
  bool _busy = false;

  @override
  void dispose() {
    _pasted.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _busy = true;
      _complaint = null;
    });

    final complaint = await action();

    if (!mounted) return;

    setState(() {
      _busy = false;
      _complaint = complaint;
    });

    if (complaint == null) _pasted.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminProvider);
    final admin = ref.read(adminProvider.notifier);

    return Column(
      children: [
        PaneHeader(
          title: 'Signing key',
          note: state.readyToIssue
              ? 'Set up on this machine. Licences can be issued.'
              : 'Not set up. Nothing can be issued until it is.',
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Gap.l),
            children: [
              if (_complaint != null) ...[
                Trouble(_complaint!),
                const SizedBox(height: Gap.m),
              ],
              if (state.readyToIssue)
                ..._settledUp(context, state, admin)
              else
                ..._notYet(context, admin),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _settledUp(
    BuildContext context,
    AdminState state,
    AdminNotifier admin,
  ) {
    final publicKey = state.publicKey;

    return [
      if (publicKey == null)
        const Trouble(
          'The key on this machine could not be read. Nothing can be issued '
          'until it is replaced.',
        )
      else ...[
        const SectionHeading(
          'The public half',
          note: 'Every copy of the app must be built with this, or it will '
              'not accept anything issued here.',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Gap.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  publicKey,
                  style: const TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 12.5,
                    color: Brand.ink,
                  ),
                ),
                const SizedBox(height: Gap.m),
                ButtonRow([
                  OutlinedButton.icon(
                    onPressed: () => copyAndSay(
                      context,
                      'flutter build macos '
                          '--dart-define=LICENCE_PUBLIC_KEY=$publicKey',
                      'Build command copied',
                    ),
                    icon: const Icon(Icons.terminal_outlined, size: 19),
                    label: const Text('Copy build command'),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ],
      const SizedBox(height: Gap.l),
      const SectionHeading('Keeping it safe'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(Gap.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Keep a copy of the private key somewhere other than this '
                'machine — a password manager, or paper in a safe.',
                style: TextStyle(height: 1.45),
              ),
              const SizedBox(height: Gap.s),
              const Text(
                'If this disk is lost and the key with it, no licence can '
                'ever be issued or renewed for any dairy already running the '
                'app, because every copy of it checks against this one key. '
                'The licences already sent go on working; there is simply no '
                'way to make another.',
                style: TextStyle(height: 1.45, color: Brand.inkSoft),
              ),
              const SizedBox(height: Gap.m),
              SelectableText(
                'Kept at ${admin.folder}/signing-key.txt, inside this app\'s '
                'own folder, where no other app can reach it. What keeps it '
                'from somebody holding this machine is FileVault, and '
                'nothing else, so FileVault must be on.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: Gap.m),
              ButtonRow([
                OutlinedButton.icon(
                  onPressed: _busy ? null : _showPrivateKey,
                  icon: const Icon(Icons.visibility_outlined, size: 19),
                  label: const Text('Show private key'),
                ),
                TextButton.icon(
                  onPressed: _busy ? null : _confirmForget,
                  icon: const Icon(Icons.logout, size: 19),
                  label: const Text('Remove from this machine'),
                ),
              ]),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _notYet(BuildContext context, AdminNotifier admin) => [
    Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Brand.warning,
                  size: 21,
                ),
                const SizedBox(width: Gap.s + 2),
                Text(
                  'No signing key on this machine',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: Gap.s + 4),
            const Text(
              'A licence is signed with a private key that only you hold. '
              'The app holds the matching public half, which can check a '
              'licence and cannot make one. Nothing can be issued until a '
              'key is here.',
              style: TextStyle(height: 1.45),
            ),
          ],
        ),
      ),
    ),
    const SizedBox(height: Gap.l),
    const SectionHeading(
      'If you already have one',
      note: 'Paste it as it was given to you.',
    ),
    Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Field(label: 'Private key', controller: _pasted, lines: 3),
            const SizedBox(height: Gap.m),
            ButtonRow([
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _run(() => admin.useSigningKey(_pasted.text)),
                child: const Text('Use this key'),
              ),
            ]),
          ],
        ),
      ),
    ),
    const SizedBox(height: Gap.l),
    const SectionHeading(
      'If you do not',
      note: 'Do this once, on the machine you will issue from.',
    ),
    Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Every app you build afterwards must be built with the public '
              'half it gives you, or it will not accept anything you issue. '
              'A key already made here cannot be replaced, because that '
              'would strand every licence already sent.',
              style: TextStyle(height: 1.45),
            ),
            const SizedBox(height: Gap.m),
            ButtonRow([
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _run(admin.makeSigningKey),
                icon: const Icon(Icons.add_moderator_outlined, size: 19),
                label: const Text('Make a new signing key'),
              ),
            ]),
          ],
        ),
      ),
    ),
  ];

  Future<void> _showPrivateKey() async {
    final key = ref.read(adminProvider).signingKey;

    if (key == null) return;

    final copy = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Private key'),
        content: SizedBox(
          width: 460,
          child: SelectableText(
            key,
            style: const TextStyle(fontFamily: 'Menlo', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Copy'),
          ),
        ],
      ),
    );

    if ((copy ?? false) && mounted) {
      await copyAndSay(
        context,
        key,
        'Private key copied — paste it somewhere safe',
      );
    }
  }

  Future<void> _confirmForget() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove the signing key?'),
        content: const Text(
          'Nothing can be issued or renewed from this machine afterwards. '
          'Licences already sent go on working — the app checks them '
          'against the public half, which it already has. Only do this if '
          'you have the private key written down somewhere else.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Brand.danger),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (sure ?? false) {
      await ref.read(adminProvider.notifier).forgetSigningKey();
    }
  }
}
