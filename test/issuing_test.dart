import 'package:doodhsathi_admin/data/dairy.dart';
import 'package:doodhsathi_admin/data/issuing.dart';
import 'package:doodhsathi_admin/data/register.dart';
import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter_test/flutter_test.dart';

late SigningKeys _keys;

IssueOutcome _issue(
  Register register, {
  String code = 'D001',
  String name = 'Ganesh Dairy',
  String contact = '',
  String village = '',
  String notes = '',
  int months = 12,
  int days = 0,
  int centres = 0,
  int paid = 0,
  String reference = '',
  String? key,
  DateTime? now,
}) =>
    issueLicence(
      register,
      IssueRequest(
        code: code,
        name: name,
        contact: contact,
        village: village,
        notes: notes,
        months: months,
        days: days,
        centres: centres,
        amountPaid: paid,
        reference: reference,
      ),
      privateKey: key ?? _keys.privateKey,
      now: now ?? DateTime(2027, 1, 1, 10),
    );

void main() {
  setUpAll(() => _keys = generateSigningKeys());

  group('issuing to a new dairy', () {
    test('produces a key the app would accept', () {
      final outcome = _issue(const Register.empty());

      expect(outcome.ok, isTrue);

      final reading = readLicenceKey(
        outcome.keyText!,
        publicKeyBase64: _keys.publicKey,
      );

      expect(reading.ok, isTrue);
      expect(reading.licence!.dairyCode, 'D001');
      expect(reading.licence!.dairyName, 'Ganesh Dairy');
    });

    test('records the dairy in the register', () {
      final outcome = _issue(
        const Register.empty(),
        contact: '9876543210',
        village: 'Shirur',
        paid: 2400,
        reference: 'INV-2027-014',
      );

      final dairy = outcome.register!.find('D001')!;

      expect(dairy.name, 'Ganesh Dairy');
      expect(dairy.contact, '9876543210');
      expect(dairy.village, 'Shirur');
      expect(dairy.issues.single.amountPaid, 2400);
      expect(dairy.issues.single.reference, 'INV-2027-014');
    });

    test('records exactly the key that was sent, so it can be resent', () {
      final outcome = _issue(const Register.empty());

      expect(outcome.register!.find('D001')!.issues.single.keyText,
          outcome.keyText);
    });

    test('a lower case code is taken as the capitals it means', () {
      // Typed into the form in a hurry. The licence has to carry one
      // spelling, because the app stamps every record with it.
      final outcome = _issue(const Register.empty(), code: 'd001');

      expect(outcome.ok, isTrue);
      expect(outcome.register!.find('D001'), isNotNull);
    });

    test('the dates are the end of the day a year out', () {
      final outcome = _issue(
        const Register.empty(),
        now: DateTime(2027, 1, 1, 5),
        months: 12,
      );

      final licence = readLicenceKey(
        outcome.keyText!,
        publicKeyBase64: _keys.publicKey,
      ).licence!;

      expect(licence.expiresAt, DateTime(2028, 1, 1, 23, 59, 59));
    });

    test('a trial is counted in days', () {
      final outcome = _issue(
        const Register.empty(),
        months: 0,
        days: 15,
        now: DateTime(2027, 1, 1),
      );

      expect(outcome.register!.find('D001')!.expiresAt,
          DateTime(2027, 1, 16, 23, 59, 59));
    });

    test('centres paid for travel in the licence', () {
      final outcome = _issue(const Register.empty(), centres: 3);

      final licence = readLicenceKey(
        outcome.keyText!,
        publicKeyBase64: _keys.publicKey,
      ).licence!;

      expect(licence.centres, 3);
    });
  });

  group('renewing', () {
    Register withOne() => _issue(
      const Register.empty(),
      contact: '9876543210',
      village: 'Shirur',
      notes: 'pays in cash',
      paid: 2400,
      now: DateTime(2027, 1, 1),
    ).register!;

    test('adds a second licence rather than a second dairy', () {
      final after = _issue(withOne(), now: DateTime(2028, 1, 1)).register!;

      expect(after.dairies, hasLength(1));
      expect(after.find('D001')!.issues, hasLength(2));
    });

    test('the dairy now runs to the later date', () {
      final after = _issue(withOne(), now: DateTime(2028, 1, 1)).register!;

      expect(after.find('D001')!.expiresAt!.year, 2029);
    });

    test('a short licence does not shorten a longer one already held', () {
      // Issued by mistake, or as a stopgap. The dairy's machine will take
      // whichever it is given, so what is shown here must be the longest.
      final after = _issue(withOne(), months: 0, days: 7,
          now: DateTime(2027, 2, 1)).register!;

      expect(after.find('D001')!.expiresAt!.year, 2028);
    });

    test('an empty contact field does not erase the number on file', () {
      final after = _issue(withOne(), now: DateTime(2028, 1, 1)).register!;

      expect(after.find('D001')!.contact, '9876543210');
      expect(after.find('D001')!.village, 'Shirur');
      expect(after.find('D001')!.notes, 'pays in cash');
    });

    test('a contact that was typed does replace it', () {
      final after = _issue(withOne(), contact: '9000000000',
          now: DateTime(2028, 1, 1)).register!;

      expect(after.find('D001')!.contact, '9000000000');
    });

    test('a renamed dairy is renamed', () {
      final after = _issue(withOne(), name: 'Ganesh Milk Dairy',
          now: DateTime(2028, 1, 1)).register!;

      expect(after.find('D001')!.name, 'Ganesh Milk Dairy');
    });

    test('money paid adds up over the renewals', () {
      final after = _issue(withOne(), paid: 2400,
          now: DateTime(2028, 1, 1)).register!;

      expect(after.find('D001')!.paidInAll, 4800);
    });

    test('the old key is still there to resend', () {
      final before = withOne();
      final first = before.find('D001')!.issues.single.keyText;

      final after = _issue(before, now: DateTime(2028, 1, 1)).register!;

      expect(after.find('D001')!.issues.first.keyText, first);
    });
  });

  group('refusing', () {
    test('with no signing key, nothing is issued and nothing recorded', () {
      final outcome = issueLicence(
        const Register.empty(),
        const IssueRequest(code: 'D001', name: 'Ganesh Dairy', months: 12),
        privateKey: null,
      );

      expect(outcome.ok, isFalse);
      expect(outcome.register, isNull);
      expect(outcome.complaint, contains('signing key'));
    });

    test('a key that is not a key', () {
      final outcome = _issue(const Register.empty(), key: 'not a key at all');

      expect(outcome.ok, isFalse);
      expect(outcome.complaint, isNotNull);
    });

    test('a code belonging to another dairy', () {
      final register = Register([
        const Dairy(code: 'D001', name: 'Ganesh Dairy'),
      ]);

      // Refused only because the name differs is not the rule — the code is
      // the identity, so this is read as a renewal of D001 and allowed.
      expect(_issue(register, name: 'Another Dairy').ok, isTrue);
    });

    test('a code of the wrong shape', () {
      expect(_issue(const Register.empty(), code: 'D').ok, isFalse);
      expect(_issue(const Register.empty(), code: '1D').ok, isFalse);
      expect(_issue(const Register.empty(), code: 'D 1').ok, isFalse);
    });

    test('an empty name', () {
      final outcome = _issue(const Register.empty(), name: '   ');

      expect(outcome.ok, isFalse);
      expect(outcome.complaint, contains('name'));
    });

    test('no length at all', () {
      final outcome = _issue(const Register.empty(), months: 0, days: 0);

      expect(outcome.ok, isFalse);
      expect(outcome.complaint, contains('how long'));
    });

    test('a negative length', () {
      expect(_issue(const Register.empty(), months: -1).ok, isFalse);
    });

    test('negative centres', () {
      final outcome = _issue(const Register.empty(), centres: -2);

      expect(outcome.complaint, contains('negative'));
    });

    test('a negative amount paid', () {
      expect(_issue(const Register.empty(), paid: -1).ok, isFalse);
    });

    test('a name holding the separator the format is built on', () {
      final outcome = _issue(const Register.empty(), name: 'Ganesh|Dairy');

      expect(outcome.ok, isFalse);
      expect(outcome.complaint, contains('|'));
    });

    test('a reference holding the separator', () {
      expect(_issue(const Register.empty(), reference: 'INV|1').ok, isFalse);
    });

    test('a refusal leaves the register it was given untouched', () {
      final before = Register([const Dairy(code: 'D001', name: 'A')]);

      _issue(before, code: 'D002', months: 0, days: 0);

      expect(before.dairies, hasLength(1));
    });
  });

  group('what the dairy is then shown', () {
    test('a fresh year-long licence reads as valid on the day', () {
      final now = DateTime(2027, 1, 1, 5);
      final after = _issue(const Register.empty(), now: now).register!;

      expect(after.find('D001')!.standing(now: now).state, LicenceState.valid);
    });

    test('it reads as ending soon a fortnight before it does', () {
      final after = _issue(const Register.empty(),
          now: DateTime(2027, 1, 1)).register!;

      final standing = after.find('D001')!.standing(now: DateTime(2027, 12, 20));

      expect(standing.state, LicenceState.endingSoon);
      expect(standing.days, 12);
    });

    test('and as expired the day after', () {
      final after = _issue(const Register.empty(),
          now: DateTime(2027, 1, 1)).register!;

      expect(after.find('D001')!.standing(now: DateTime(2028, 1, 2)).state,
          LicenceState.expired);
    });

    test('a dairy with nothing issued reads as having none', () {
      const dairy = Dairy(code: 'D001', name: 'A Dairy');

      expect(dairy.standing().state, LicenceState.none);
    });
  });
}
