import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import 'look.dart';

/// The signing key: making one, or taking the one you already have.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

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
    final publicKey = state.publicKey;

    return Scaffold(
      appBar: AppBar(title: const Text('Signing key')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (_complaint != null) ...[
            Trouble(_complaint!),
            const SizedBox(height: 16),
          ],
          if (state.readyToIssue) ...[
            Text('A signing key is set up on this machine.',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            _publicKeyCard(publicKey),
            const SizedBox(height: 24),
            const Text(
              'Keep a copy of the private key somewhere other than this '
              'machine — a password manager, or paper in a safe. If this '
              'disk is lost and the key with it, no licence can ever be '
              'issued or renewed for any dairy already running the app, '
              'because every copy of it checks against this one key.',
            ),
            const SizedBox(height: 8),
            SelectableText(
              'It is kept at ${admin.folder}/signing-key.txt, inside this '
              'app\'s own folder, where no other app can reach it. What '
              'keeps it from somebody holding this machine is FileVault, '
              'and nothing else, so FileVault must be on.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            ButtonRow([
              OutlinedButton.icon(
                onPressed: _busy ? null : _showPrivateKey,
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Show private key'),
              ),
              TextButton.icon(
                onPressed: _busy ? null : _confirmForget,
                icon: const Icon(Icons.logout),
                label: const Text('Remove from this machine'),
              ),
            ]),
          ] else ...[
            Text('No signing key on this machine.',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'A licence is signed with a private key that only you hold. '
              'The app holds the matching public half, which can check a '
              'licence and cannot make one. Nothing can be issued until a '
              'key is here.',
            ),
            const SizedBox(height: 24),
            Text('If you already have one',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Field(
              label: 'Private key',
              controller: _pasted,
              lines: 3,
              help: 'Paste it as it was given to you.',
            ),
            const SizedBox(height: 12),
            ButtonRow([
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _run(() => admin.useSigningKey(_pasted.text)),
                child: const Text('Use this key'),
              ),
            ]),
            const SizedBox(height: 32),
            Text('If you do not', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            const Text(
              'Make one here. Do this once, on the machine you will issue '
              'from. Every app you build afterwards must be built with the '
              'public half it gives you, or it will not accept anything you '
              'issue.',
            ),
            const SizedBox(height: 12),
            ButtonRow([
              OutlinedButton(
                onPressed: _busy ? null : () => _run(admin.makeSigningKey),
                child: const Text('Make a new signing key'),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _publicKeyCard(String? publicKey) {
    if (publicKey == null) {
      return const Trouble(
        'The key on this machine could not be read. Nothing can be issued '
        'until it is replaced.',
      );
    }

    final build =
        'flutter build macos --dart-define=LICENCE_PUBLIC_KEY=$publicKey';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Build the app with this public key:'),
            const SizedBox(height: 8),
            SelectableText(
              publicKey,
              style: const TextStyle(fontFamily: 'Menlo'),
            ),
            const SizedBox(height: 12),
            ButtonRow([
              OutlinedButton.icon(
                onPressed: () => _copy(build, 'Build command copied'),
                icon: const Icon(Icons.copy_all_outlined),
                label: const Text('Copy build command'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _copy(String text, String said) async {
    await Clipboard.setData(ClipboardData(text: text));

    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(said)));
  }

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

    if (copy ?? false) await _copy(key, 'Private key copied — paste it somewhere safe');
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
