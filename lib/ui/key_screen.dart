import 'package:flutter/material.dart';

import '../data/dairy.dart';
import 'nav.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets.dart';

/// The key, ready to send.
///
/// A page of its own rather than a dialog, because this is the thing the
/// whole tool exists to produce. It gets read, copied, and sometimes read
/// aloud down a telephone.
class KeyScreen extends StatelessWidget {
  const KeyScreen({
    super.key,
    required this.dairy,
    required this.issue,
    required this.nav,
    this.heading = 'Licence issued',
  });

  final Dairy dairy;
  final Issue issue;
  final Nav nav;
  final String heading;

  /// What gets pasted into WhatsApp: a line the dairy can understand, then
  /// the key. The greeting matters — a bare block of base64 arriving on a
  /// phone looks like something to delete.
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
  Widget build(BuildContext context) => Column(
    children: [
      PaneHeader(
        title: heading,
        note: '${dairy.name}  ·  ${dairy.code}',
        onBack: nav.back,
        actions: [
          TextButton.icon(
            onPressed: () => nav.openDairy(dairy.code),
            icon: const Icon(Icons.person_outline, size: 19),
            label: const Text('Open the dairy'),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Brand.success,
                          size: 21,
                        ),
                        const SizedBox(width: Gap.s + 2),
                        Expanded(
                          child: Text(
                            'Valid until '
                            '${dayMonthYear.format(issue.expiresAt)}'
                            '${issue.centres == 0 ? '' : '  ·  ${issue.centres} centres'}'
                            '${issue.amountPaid == 0 ? '' : '  ·  ${rupees.format(issue.amountPaid)}'}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gap.m),
                    ButtonRow([
                      FilledButton.icon(
                        onPressed: () => copyAndSay(
                          context,
                          message,
                          'Message copied — paste it into WhatsApp',
                        ),
                        icon: const Icon(Icons.chat_outlined, size: 19),
                        label: const Text('Copy message for WhatsApp'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => copyAndSay(
                          context,
                          issue.keyText,
                          'Key copied',
                        ),
                        icon: const Icon(Icons.key_outlined, size: 19),
                        label: const Text('Copy the key only'),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Gap.l),
            const SectionHeading(
              'What they receive',
              note: 'Exactly this, greeting and all.',
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Gap.m),
                child: SelectableText(
                  message,
                  style: const TextStyle(
                    fontFamily: 'Menlo',
                    fontSize: 12,
                    height: 1.5,
                    color: Brand.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(height: Gap.m),
            Text(
              'This key is kept against the dairy, so it can be sent again '
              'later without issuing a new one.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ],
  );
}
