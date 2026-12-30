import 'package:doodhsathi_licence/doodhsathi_licence.dart';

import 'dairy.dart';
import 'register.dart';

/// What was filled in on the form.
class IssueRequest {
  const IssueRequest({
    required this.code,
    required this.name,
    this.contact = '',
    this.village = '',
    this.notes = '',
    this.months = 0,
    this.days = 0,
    this.centres = 0,
    this.amountPaid = 0,
    this.reference = '',
  });

  final String code;
  final String name;
  final String contact;
  final String village;
  final String notes;

  /// Months because that is how a dairy is billed, days as well because a
  /// trial is counted in them. At least one of the two is needed.
  final int months;
  final int days;

  /// Centres paid for. Zero means no limit.
  final int centres;

  /// Rupees.
  final int amountPaid;

  /// An invoice or receipt number, for finding this again. Never sent.
  final String reference;
}

/// What came of trying to issue one.
///
/// Either a complaint to put on the form, or a register to save and a key
/// to send — never both, and never neither.
class IssueOutcome {
  const IssueOutcome.refused(String this.complaint)
    : register = null,
      dairy = null,
      keyText = null;

  const IssueOutcome.issued({
    required Register this.register,
    required Dairy this.dairy,
    required String this.keyText,
  }) : complaint = null;

  final String? complaint;

  /// The register with this licence recorded in it, ready to be written.
  final Register? register;

  final Dairy? dairy;

  /// The text to send the dairy.
  final String? keyText;

  bool get ok => keyText != null;
}

/// Issues a licence and records it against the dairy.
///
/// One function, with no disk and no widgets in it, because this is the
/// only thing in the tool that matters: it decides what a dairy is sent and
/// what is written down about what they were sent. A licence signed but not
/// recorded is a licence nobody can resend; a licence recorded but not
/// signed is a dairy told they have one when they do not. So both come out
/// of here together or neither does.
IssueOutcome issueLicence(
  Register register,
  IssueRequest request, {
  required String? privateKey,
  DateTime? now,
}) {
  if (privateKey == null || privateKey.trim().isEmpty) {
    return const IssueOutcome.refused(
      'No signing key has been set up on this machine, so nothing can be '
      'issued. Set one up first.',
    );
  }

  final code = request.code.trim().toUpperCase();
  final held = register.find(code);

  // A code already in the register is a renewal, not a clash — the whole
  // point of the register is that the same dairy comes back.
  final wrongCode = codeComplaint(code, register: register, allowing: held?.code);

  if (wrongCode != null) return IssueOutcome.refused(wrongCode);

  final name = request.name.trim();

  if (name.isEmpty) return const IssueOutcome.refused('Enter the dairy name.');

  if (request.months <= 0 && request.days <= 0) {
    return const IssueOutcome.refused(
      'Say how long this licence runs for, in months or in days.',
    );
  }

  if (request.months < 0 || request.days < 0) {
    return const IssueOutcome.refused('A licence cannot run backwards.');
  }

  if (request.centres < 0) {
    return const IssueOutcome.refused('Centres cannot be a negative number.');
  }

  if (request.amountPaid < 0) {
    return const IssueOutcome.refused('Paid cannot be a negative number.');
  }

  final issuedAt = now ?? DateTime.now();

  final licence = Licence(
    dairyCode: code,
    dairyName: name,
    issuedAt: issuedAt,
    expiresAt: expiryFrom(
      issuedAt,
      months: request.months,
      days: request.days,
    ),
    centres: request.centres,
    reference: request.reference.trim(),
  );

  // Asked before signing rather than caught after, so that a field the app
  // could not read back is never turned into a key at all.
  final wrongLicence = licenceComplaint(licence);

  if (wrongLicence != null) return IssueOutcome.refused(wrongLicence);

  final String keyText;

  try {
    keyText = signLicence(licence, privateKey);
  } catch (_) {
    return const IssueOutcome.refused(
      'That signing key could not be used. Check it was pasted whole.',
    );
  }

  final issue = Issue(
    issuedAt: licence.issuedAt,
    expiresAt: licence.expiresAt,
    keyText: keyText,
    centres: licence.centres,
    reference: licence.reference,
    amountPaid: request.amountPaid,
  );

  final dairy = (held ?? Dairy(code: code, name: name)).with_(
    name: name,
    // A renewal leaves what is already known alone unless something was
    // typed, so that renewing from a half-filled form does not quietly
    // erase a phone number recorded a year ago.
    contact: request.contact.trim().isEmpty ? null : request.contact.trim(),
    village: request.village.trim().isEmpty ? null : request.village.trim(),
    notes: request.notes.trim().isEmpty ? null : request.notes.trim(),
    issues: [...?held?.issues, issue],
  );

  return IssueOutcome.issued(
    register: register.save(dairy),
    dairy: dairy,
    keyText: keyText,
  );
}
