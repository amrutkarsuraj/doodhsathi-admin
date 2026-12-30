import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Plain and quiet on purpose. This is a tool used by one person at a desk,
/// not something a dairy ever sees, so it needs to be legible and nothing
/// else.
ThemeData adminTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF1B6B4A),
    brightness: Brightness.light,
  );

  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    visualDensity: VisualDensity.compact,
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      isDense: true,
    ),
  );
}

final dayMonthYear = DateFormat('d MMM yyyy');
final rupees = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

/// One colour per standing, used for every dot, chip and banner, so that
/// red always means the same thing wherever it appears.
Color standingColour(LicenceState state, ColorScheme scheme) =>
    switch (state) {
      LicenceState.valid => const Color(0xFF1B6B4A),
      LicenceState.endingSoon => const Color(0xFFB26A00),
      LicenceState.expired => scheme.error,
      LicenceState.none => scheme.outline,
    };

/// The short form, for a list: 'Ends in 9 days', 'Ended 3 days ago'.
String standingShort(LicenceStanding standing) => switch (standing.state) {
  LicenceState.none => 'Nothing issued',
  LicenceState.valid =>
    'Until ${dayMonthYear.format(standing.licence!.expiresAt)}',
  LicenceState.endingSoon => standing.days == 0
      ? 'Ends today'
      : 'Ends in ${standing.days} ${standing.days == 1 ? 'day' : 'days'}',
  LicenceState.expired => standing.days == -1
      ? 'Ended yesterday'
      : 'Ended ${-standing.days} days ago',
};

class StandingDot extends StatelessWidget {
  const StandingDot(this.state, {super.key, this.size = 10});

  final LicenceState state;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: standingColour(state, Theme.of(context).colorScheme),
      shape: BoxShape.circle,
    ),
  );
}

/// A row of buttons that wraps rather than overflowing.
///
/// A Row of buttons on a window somebody has dragged narrow is a red stripe
/// across the page. This is not worth being caught by twice.
class ButtonRow extends StatelessWidget {
  const ButtonRow(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: children);
}

/// Says what went wrong, in a box that cannot be missed.
class Trouble extends StatelessWidget {
  const Trouble(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        message,
        style: TextStyle(color: scheme.onErrorContainer),
      ),
    );
  }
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
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? help;
  final double? width;
  final TextInputType? keyboard;
  final bool capitals;
  final int lines;

  /// A box that shows a value which this form is not the place to change.
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final box = TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: lines,
      readOnly: readOnly,
      canRequestFocus: !readOnly,
      textCapitalization:
          capitals ? TextCapitalization.characters : TextCapitalization.none,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: help,
        helperMaxLines: 3,
        filled: readOnly,
      ),
    );

    return width == null ? box : SizedBox(width: width, child: box);
  }
}
