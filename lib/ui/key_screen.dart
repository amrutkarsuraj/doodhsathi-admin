import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/dairy.dart';
import 'look.dart';

/// The key, ready to send.
///
/// Shown on its own page rather than in a dialog, because this is the thing
/// the whole tool exists to produce and it gets read, copied and sometimes
/// read aloud over a phone.
class KeyScreen extends StatelessWidget {
  const KeyScreen({
    super.key,
    required this.dairy,
    required this.issue,
    this.heading = 'Licence issued',
  });

  final Dairy dairy;
  final Issue issue;
  final String heading;

  /// What gets pasted into WhatsApp: a line the dairy can understand, then
  /// the key. The greeting matters — a bare block of base64 arriving on a
  /// phone looks like something to be deleted.
  String get message => [
    'DoodhSathi licence for ${dairy.name} (${dairy.code})',
    'Valid until ${dayMonthYear.format(issue.expiresAt)}',
    '',
    'Open DoodhSathi, go to Settings, then Licence, and paste everything '
        'below into the box.',
    '',
    issue.keyText,
  ].join('\n');

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(heading)),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          '${dairy.name} (${dairy.code})',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          'Valid until ${dayMonthYear.format(issue.expiresAt)}'
          '${issue.centres == 0 ? '' : ' · ${issue.centres} centres'}'
          '${issue.amountPaid == 0 ? '' : ' · ${rupees.format(issue.amountPaid)}'}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        ButtonRow([
          FilledButton.icon(
            onPressed: () => _copy(context, message, 'Message copied — paste it into WhatsApp'),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('Copy message for WhatsApp'),
          ),
          OutlinedButton.icon(
            onPressed: () => _copy(context, issue.keyText, 'Key copied'),
            icon: const Icon(Icons.key_outlined),
            label: const Text('Copy the key only'),
          ),
        ]),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              message,
              style: const TextStyle(fontFamily: 'Menlo', fontSize: 12),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'This key is kept against the dairy, so it can be sent again '
          'later without issuing a new one.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );

  static Future<void> _copy(
    BuildContext context,
    String text,
    String said,
  ) async {
    await Clipboard.setData(ClipboardData(text: text));

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(said)));
  }
}
