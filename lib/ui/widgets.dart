import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'theme.dart';

final dayMonthYear = DateFormat('d MMM yyyy');
final rupees = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

/// One colour per standing, so red means the same thing on every page.
Color standingColour(LicenceState state) => switch (state) {
  LicenceState.valid => Brand.success,
  LicenceState.endingSoon => Brand.warning,
  LicenceState.expired => Brand.danger,
  LicenceState.none => Brand.inkSoft,
};

/// The short form, for a row in a table.
String standingShort(LicenceStanding standing) => switch (standing.state) {
  LicenceState.none => 'Nothing issued',
  LicenceState.valid => dayMonthYear.format(standing.licence!.expiresAt),
  LicenceState.endingSoon => standing.days == 0
      ? 'Ends today'
      : '${standing.days} ${standing.days == 1 ? 'day' : 'days'} left',
  LicenceState.expired => standing.days == -1
      ? 'Ended yesterday'
      : 'Ended ${-standing.days} days ago',
};

/// A coloured word, not a bare dot. A dot needs a legend; this does not.
class StatusChip extends StatelessWidget {
  const StatusChip(this.standing, {super.key, this.long = false});

  final LicenceStanding standing;

  /// The full sentence, for a page about one dairy.
  final bool long;

  @override
  Widget build(BuildContext context) {
    final colour = standingColour(standing.state);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colour.withValues(alpha: 0.30)),
      ),
      child: Text(
        long ? standing.headline : standingShort(standing),
        style: TextStyle(
          color: colour,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// A figure with its name under it.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.tone,
    this.icon,
  });

  final String label;
  final String value;

  /// Coloured only when the figure is one to act on. A count of dairies is
  /// not news; a count of expired licences is.
  final Color? tone;

  final IconData? icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(Gap.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: tone ?? Brand.inkSoft),
                const SizedBox(width: Gap.xs + 2),
              ],
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.s),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: tone ?? Brand.ink,
            ),
          ),
        ],
      ),
    ),
  );
}

/// A heading over a block, with room for a button on the right.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.note, this.trailing});

  final String title;
  final String? note;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Gap.s),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Not upper-cased. It reads worse for anyone whose first
              // language is not English, a screen reader spells it out
              // letter by letter, and the weight and letter spacing already
              // mark it as a heading.
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              if (note != null) ...[
                const SizedBox(height: 2),
                Text(note!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

/// Says what went wrong, in a box that cannot be missed.
class Trouble extends StatelessWidget {
  const Trouble(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(Gap.m),
    decoration: BoxDecoration(
      color: Brand.danger.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Brand.danger.withValues(alpha: 0.35)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline, size: 19, color: Brand.danger),
        const SizedBox(width: Gap.s + 2),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: Brand.danger, height: 1.4),
          ),
        ),
      ],
    ),
  );
}

/// What a page says when it has nothing to show, which is a dairy's first
/// morning with it and never an error.
class Nothing extends StatelessWidget {
  const Nothing({
    super.key,
    required this.icon,
    required this.title,
    required this.line,
    this.action,
  });

  final IconData icon;
  final String title;
  final String line;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: Gap.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: Brand.line),
          const SizedBox(height: Gap.m),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.xs + 2),
          SizedBox(
            width: 380,
            child: Text(
              line,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (action != null) ...[const SizedBox(height: Gap.l), action!],
        ],
      ),
    ),
  );
}

/// A row of buttons that wraps rather than overflowing.
///
/// A Row of buttons in a window somebody has dragged narrow is a red stripe
/// across the page. Not worth being caught by twice.
class ButtonRow extends StatelessWidget {
  const ButtonRow(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: Gap.s + 2, runSpacing: Gap.s + 2, children: children);
}

/// A labelled box, the same everywhere.
class Field extends StatelessWidget {
  const Field({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.help,
    this.width,
    this.keyboard,
    this.capitals = false,
    this.lines = 1,
    this.readOnly = false,
    this.prefix,
    this.onChanged,
    this.onSubmitted,
    this.focus,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? help;
  final double? width;
  final TextInputType? keyboard;
  final bool capitals;
  final int lines;

  /// A box showing a value this form is not the place to change.
  final bool readOnly;

  final String? prefix;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final FocusNode? focus;

  @override
  Widget build(BuildContext context) {
    final box = TextField(
      controller: controller,
      focusNode: focus,
      keyboardType: keyboard,
      maxLines: lines,
      readOnly: readOnly,
      canRequestFocus: !readOnly,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: readOnly ? const TextStyle(color: Brand.inkSoft) : null,
      textCapitalization:
          capitals ? TextCapitalization.characters : TextCapitalization.none,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: help,
        helperMaxLines: 3,
        prefixText: prefix,
        fillColor: readOnly ? Brand.background : Brand.card,
      ),
    );

    return width == null ? box : SizedBox(width: width, child: box);
  }
}

/// A label and a value, side by side, for a block of details.
class DetailLine extends StatelessWidget {
  const DetailLine(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.s + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}

/// Copies text and says so, because a copy button that looks the same before
/// and after leaves somebody pasting an empty clipboard into WhatsApp.
Future<void> copyAndSay(
  BuildContext context,
  String text,
  String said,
) async {
  await Clipboard.setData(ClipboardData(text: text));

  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
          const SizedBox(width: Gap.s + 2),
          Expanded(child: Text(said)),
        ],
      ),
      duration: const Duration(seconds: 3),
    ),
  );
}
