import 'package:doodhsathi_licence/doodhsathi_licence.dart';

/// One licence, as it was issued.
///
/// The key text is kept exactly as it was sent. A dairy that has lost the
/// message can be sent the same key again, which is a two minute job; making
/// a fresh one for the same period is how a dairy ends up holding two
/// licences and reading the wrong one back over the phone.
class Issue {
  const Issue({
    required this.issuedAt,
    required this.expiresAt,
    required this.keyText,
    this.centres = 0,
    this.reference = '',
    this.amountPaid = 0,
  });

  final DateTime issuedAt;
  final DateTime expiresAt;

  /// Exactly what was sent to the dairy.
  final String keyText;

  final int centres;

  /// An invoice or receipt number. Never shown to the dairy.
  final String reference;

  /// Rupees. Whole, because that is how a dairy pays.
  final int amountPaid;

  Map<String, dynamic> toJson() => {
    'issuedAt': issuedAt.toIso8601String(),
    'expiresAt': expiresAt.toIso8601String(),
    'keyText': keyText,
    'centres': centres,
    'reference': reference,
    'amountPaid': amountPaid,
  };

  static Issue? fromJson(Map<String, dynamic> json) {
    final issued = DateTime.tryParse('${json['issuedAt']}');
    final expires = DateTime.tryParse('${json['expiresAt']}');
    final key = json['keyText'];

    // A record missing either date or the key itself is not an issue that
    // can be reasoned about or resent, so it is dropped rather than
    // guessed at.
    if (issued == null || expires == null || key is! String) return null;

    return Issue(
      issuedAt: issued,
      expiresAt: expires,
      keyText: key,
      centres: _whole(json['centres']),
      reference: '${json['reference'] ?? ''}',
      amountPaid: _whole(json['amountPaid']),
    );
  }
}

/// A dairy, and everything that has been issued to it.
class Dairy {
  const Dairy({
    required this.code,
    required this.name,
    this.contact = '',
    this.village = '',
    this.notes = '',
    this.issues = const [],
  });

  /// The code every record of this dairy is stamped with. Its identity here:
  /// two dairies cannot share one, and it never changes once records exist
  /// under it.
  final String code;

  final String name;

  /// A phone number, because that is how a licence is sent and how a dairy
  /// is chased for a renewal.
  final String contact;

  final String village;
  final String notes;

  /// Oldest first.
  final List<Issue> issues;

  /// The licence this dairy is living under, or null if none was issued.
  ///
  /// The one that runs out latest, not the one issued latest. A licence
  /// issued today for a short period does not undo a longer one issued
  /// last month.
  Issue? get current {
    if (issues.isEmpty) return null;

    return issues.reduce((a, b) => b.expiresAt.isAfter(a.expiresAt) ? b : a);
  }

  DateTime? get expiresAt => current?.expiresAt;

  /// Where this dairy stands, read the same way the dairy's own machine
  /// reads it, so that what is shown here is what they are being told.
  LicenceStanding standing({DateTime? now}) => standingOf(
    current == null
        ? null
        : Licence(
            dairyCode: code,
            dairyName: name,
            issuedAt: current!.issuedAt,
            expiresAt: current!.expiresAt,
            centres: current!.centres,
            reference: current!.reference,
          ),
    now: now,
  );

  int get paidInAll =>
      issues.fold(0, (sum, issue) => sum + issue.amountPaid);

  Dairy with_({
    String? name,
    String? contact,
    String? village,
    String? notes,
    List<Issue>? issues,
  }) => Dairy(
    code: code,
    name: name ?? this.name,
    contact: contact ?? this.contact,
    village: village ?? this.village,
    notes: notes ?? this.notes,
    issues: issues ?? this.issues,
  );

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'contact': contact,
    'village': village,
    'notes': notes,
    'issues': [for (final issue in issues) issue.toJson()],
  };

  static Dairy? fromJson(Map<String, dynamic> json) {
    final code = json['code'];

    // Without a code there is no dairy: nothing could be issued to it and
    // nothing of theirs could be found again.
    if (code is! String || code.isEmpty) return null;

    final raw = json['issues'];

    final issues = <Issue>[
      if (raw is List)
        for (final entry in raw)
          if (entry is Map<String, dynamic>)
            if (Issue.fromJson(entry) case final issue?) issue,
    ]..sort((a, b) => a.issuedAt.compareTo(b.issuedAt));

    return Dairy(
      code: code,
      name: '${json['name'] ?? ''}',
      contact: '${json['contact'] ?? ''}',
      village: '${json['village'] ?? ''}',
      notes: '${json['notes'] ?? ''}',
      issues: issues,
    );
  }
}

int _whole(Object? value) => switch (value) {
  final int n => n,
  final num n => n.round(),
  final String s => int.tryParse(s) ?? 0,
  _ => 0,
};
