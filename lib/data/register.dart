import 'dart:convert';

import 'package:doodhsathi_licence/doodhsathi_licence.dart';

import 'dairy.dart';

/// Every dairy that has been sold a licence.
///
/// Deliberately a plain value with no disk in it, so that the rules about
/// codes and renewals can be tested without a file anywhere.
class Register {
  const Register(this.dairies);

  const Register.empty() : dairies = const [];

  /// By code, ascending, so the list reads the same way twice.
  final List<Dairy> dairies;

  Dairy? find(String code) {
    final wanted = code.trim().toUpperCase();

    for (final dairy in dairies) {
      if (dairy.code.toUpperCase() == wanted) return dairy;
    }

    return null;
  }

  /// Adds a dairy, or replaces the one already under that code.
  Register save(Dairy dairy) {
    final kept = [
      for (final held in dairies)
        if (held.code.toUpperCase() != dairy.code.toUpperCase()) held,
      dairy,
    ]..sort((a, b) => a.code.compareTo(b.code));

    return Register(kept);
  }

  Register remove(String code) => Register([
    for (final held in dairies)
      if (held.code.toUpperCase() != code.trim().toUpperCase()) held,
  ]);

  /// Who to chase, soonest to run out first.
  ///
  /// Expired dairies come before dairies that are merely close, because
  /// they are already being shown a red banner every morning and are the
  /// ones most likely to be about to telephone.
  List<Dairy> dueForRenewal({DateTime? now}) {
    final due = [
      for (final dairy in dairies)
        if (dairy.standing(now: now).shouldWarn) dairy,
    ];

    due.sort((a, b) {
      final left = a.expiresAt;
      final right = b.expiresAt;

      // A dairy with nothing issued at all has no date to sort by and
      // belongs at the end: there is nothing to renew, only something to
      // send for the first time.
      if (left == null) return right == null ? a.code.compareTo(b.code) : 1;
      if (right == null) return -1;

      return left.compareTo(right);
    });

    return due;
  }

  int get paidInAll =>
      dairies.fold(0, (sum, dairy) => sum + dairy.paidInAll);

  /// The next code in the ordinary run, for the form to start from.
  ///
  /// Counted from what is already in the register rather than from a stored
  /// number, so that deleting the register's last row does not hand the
  /// same code out twice.
  String suggestNextCode({String prefix = 'D', int width = 3}) {
    var highest = 0;

    final shape = RegExp('^$prefix([0-9]+)\$', caseSensitive: false);

    for (final dairy in dairies) {
      final match = shape.firstMatch(dairy.code);

      if (match == null) continue;

      final number = int.tryParse(match.group(1)!) ?? 0;

      if (number > highest) highest = number;
    }

    return '$prefix${(highest + 1).toString().padLeft(width, '0')}';
  }

  String toJson() => const JsonEncoder.withIndent('  ').convert({
    'version': 1,
    'dairies': [for (final dairy in dairies) dairy.toJson()],
  });

  /// Reads a register back, keeping whatever can be read.
  ///
  /// A register that will not parse at all reads as empty rather than
  /// throwing, because the alternative is an admin tool that will not open
  /// at the moment its file is most in need of being looked at.
  static Register fromJson(String text) {
    if (text.trim().isEmpty) return const Register.empty();

    final Object? decoded;

    try {
      decoded = jsonDecode(text);
    } catch (_) {
      return const Register.empty();
    }

    if (decoded is! Map<String, dynamic>) return const Register.empty();

    final raw = decoded['dairies'];

    if (raw is! List) return const Register.empty();

    final dairies = <Dairy>[
      for (final entry in raw)
        if (entry is Map<String, dynamic>)
          if (Dairy.fromJson(entry) case final dairy?) dairy,
    ]..sort((a, b) => a.code.compareTo(b.code));

    return Register(dairies);
  }
}

/// What a code may be.
///
/// Letters and digits only, and no lower case, because it is read aloud
/// over a phone, written on a receipt and typed into a search box. A code
/// that differs from another only by case or by a space is a code that will
/// one day be entered as the wrong dairy.
final _codeShape = RegExp(r'^[A-Z][A-Z0-9]{1,9}$');

/// What is wrong with a code, or null if nothing is.
///
/// [register] is given so a code already in use is caught here, at the form,
/// rather than by overwriting a dairy's record.
String? codeComplaint(String code, {Register? register, String? allowing}) {
  final tidy = code.trim();

  if (tidy.isEmpty) return 'Enter a dairy code.';

  if (tidy != tidy.toUpperCase()) {
    return 'A dairy code is written in capitals, like D001.';
  }

  if (!_codeShape.hasMatch(tidy)) {
    return 'A dairy code is 2 to 10 letters and digits, starting with a '
        'letter, like D001.';
  }

  if (!isLicenceField(tidy)) return 'A dairy code cannot contain "|".';

  final held = register?.find(tidy);

  if (held != null && held.code.toUpperCase() != allowing?.toUpperCase()) {
    return '$tidy is already ${held.name}. Every dairy needs its own code.';
  }

  return null;
}
