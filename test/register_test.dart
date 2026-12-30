import 'package:doodhsathi_admin/data/dairy.dart';
import 'package:doodhsathi_admin/data/register.dart';
import 'package:flutter_test/flutter_test.dart';

Issue _issue({DateTime? expires, int paid = 0, DateTime? issued}) => Issue(
  issuedAt: issued ?? DateTime(2027, 1, 1),
  expiresAt: expires ?? DateTime(2028, 1, 1),
  keyText: 'DOODHSATHI-LICENCE-V1\nxx.yy\nDOODHSATHI-LICENCE-V1',
  amountPaid: paid,
);

Dairy _dairy(String code, {String name = 'A Dairy', List<Issue>? issues}) =>
    Dairy(code: code, name: name, issues: issues ?? [_issue()]);

void main() {
  group('finding a dairy', () {
    final register = Register([_dairy('D001'), _dairy('D002')]);

    test('by its code', () {
      expect(register.find('D002')!.code, 'D002');
    });

    test('however it is typed', () {
      expect(register.find('  d002 ')!.code, 'D002');
    });

    test('and null when it is not there', () {
      expect(register.find('D099'), isNull);
    });
  });

  group('saving a dairy', () {
    test('adds one that is new', () {
      final after = const Register.empty().save(_dairy('D001'));

      expect(after.dairies, hasLength(1));
    });

    test('replaces one under the same code rather than adding a second', () {
      final after = Register([_dairy('D001', name: 'Old')])
          .save(_dairy('D001', name: 'New'));

      expect(after.dairies, hasLength(1));
      expect(after.dairies.single.name, 'New');
    });

    test('matches the code whatever its case', () {
      final after = Register([_dairy('D001')]).save(_dairy('d001'));

      expect(after.dairies, hasLength(1));
    });

    test('keeps the list in code order', () {
      final after = const Register.empty()
          .save(_dairy('D003'))
          .save(_dairy('D001'))
          .save(_dairy('D002'));

      expect([for (final d in after.dairies) d.code], ['D001', 'D002', 'D003']);
    });

    test('leaves the register it was called on alone', () {
      final before = Register([_dairy('D001')]);

      before.save(_dairy('D002'));

      expect(before.dairies, hasLength(1));
    });
  });

  test('removing a dairy takes out only that one', () {
    final after = Register([_dairy('D001'), _dairy('D002')]).remove('d001');

    expect([for (final d in after.dairies) d.code], ['D002']);
  });

  group('who is due for renewal', () {
    final now = DateTime(2027, 6, 1);

    test('a licence with a year left is not', () {
      final register = Register([
        _dairy('D001', issues: [_issue(expires: DateTime(2028, 6, 1))]),
      ]);

      expect(register.dueForRenewal(now: now), isEmpty);
    });

    test('one ending within the month is', () {
      final register = Register([
        _dairy('D001', issues: [_issue(expires: DateTime(2027, 6, 20))]),
      ]);

      expect(register.dueForRenewal(now: now), hasLength(1));
    });

    test('one already ended is', () {
      final register = Register([
        _dairy('D001', issues: [_issue(expires: DateTime(2027, 5, 1))]),
      ]);

      expect(register.dueForRenewal(now: now), hasLength(1));
    });

    test('a dairy with nothing issued is, and comes last', () {
      final register = Register([
        const Dairy(code: 'D001', name: 'Nothing issued'),
        _dairy('D002', issues: [_issue(expires: DateTime(2027, 6, 10))]),
      ]);

      final due = register.dueForRenewal(now: now);

      expect([for (final d in due) d.code], ['D002', 'D001']);
    });

    test('the soonest to run out comes first', () {
      final register = Register([
        _dairy('D001', issues: [_issue(expires: DateTime(2027, 6, 25))]),
        _dairy('D002', issues: [_issue(expires: DateTime(2027, 5, 1))]),
        _dairy('D003', issues: [_issue(expires: DateTime(2027, 6, 5))]),
      ]);

      final due = register.dueForRenewal(now: now);

      expect([for (final d in due) d.code], ['D002', 'D003', 'D001']);
    });

    test('a renewal takes a dairy off the list', () {
      final register = Register([
        _dairy('D001', issues: [
          _issue(expires: DateTime(2027, 6, 10)),
          _issue(expires: DateTime(2028, 6, 10)),
        ]),
      ]);

      expect(register.dueForRenewal(now: now), isEmpty);
    });
  });

  group('suggesting the next code', () {
    test('an empty register starts at one', () {
      expect(const Register.empty().suggestNextCode(), 'D001');
    });

    test('it carries on from the highest', () {
      final register = Register([_dairy('D001'), _dairy('D007')]);

      expect(register.suggestNextCode(), 'D008');
    });

    test('codes of another shape are not counted', () {
      final register = Register([_dairy('DTEST1'), _dairy('D004')]);

      expect(register.suggestNextCode(), 'D005');
    });

    test('it does not trip over a deleted last row', () {
      final register = Register([_dairy('D001'), _dairy('D002')]);

      expect(register.remove('D002').suggestNextCode(), 'D002');
    });

    test('past ninety-nine it keeps the width it needs', () {
      expect(Register([_dairy('D099')]).suggestNextCode(), 'D100');
      expect(Register([_dairy('D999')]).suggestNextCode(), 'D1000');
    });
  });

  group('what is wrong with a code', () {
    test('nothing, usually', () {
      expect(codeComplaint('D001'), isNull);
    });

    test('an empty one', () {
      expect(codeComplaint('   '), contains('Enter'));
    });

    test('lower case is refused rather than quietly corrected', () {
      expect(codeComplaint('d001'), contains('capitals'));
    });

    test('a single character', () {
      expect(codeComplaint('D'), contains('2 to 10'));
    });

    test('one starting with a digit', () {
      expect(codeComplaint('1D'), contains('starting with a letter'));
    });

    test('a space in the middle', () {
      expect(codeComplaint('D 01'), isNotNull);
    });

    test('one longer than ten', () {
      expect(codeComplaint('DAIRYNUMBER1'), isNotNull);
    });

    test('one already in use names who has it', () {
      final register = Register([_dairy('D001', name: 'Ganesh Dairy')]);

      expect(codeComplaint('D001', register: register),
          contains('Ganesh Dairy'));
    });

    test('a dairy keeping its own code on a renewal is allowed', () {
      final register = Register([_dairy('D001')]);

      expect(
        codeComplaint('D001', register: register, allowing: 'D001'),
        isNull,
      );
    });

    test('the test code the first dairy was given is a valid code', () {
      expect(codeComplaint('DTEST1'), isNull);
    });
  });

  group('reading a register back', () {
    test('what was written comes back', () {
      final before = Register([
        Dairy(
          code: 'D001',
          name: 'Ganesh Dairy',
          contact: '9876543210',
          village: 'Shirur',
          notes: 'pays in cash',
          issues: [_issue(paid: 2400)],
        ),
      ]);

      final after = Register.fromJson(before.toJson());

      expect(after.dairies, hasLength(1));

      final dairy = after.dairies.single;

      expect(dairy.name, 'Ganesh Dairy');
      expect(dairy.contact, '9876543210');
      expect(dairy.village, 'Shirur');
      expect(dairy.notes, 'pays in cash');
      expect(dairy.issues.single.amountPaid, 2400);
      expect(dairy.issues.single.keyText, before.dairies.single.issues.single.keyText);
    });

    test('the dates survive to the second', () {
      final issued = DateTime(2027, 3, 4, 10, 30, 15);
      final expires = DateTime(2028, 3, 3, 23, 59, 59);

      final after = Register.fromJson(
        Register([
          _dairy('D001', issues: [_issue(issued: issued, expires: expires)]),
        ]).toJson(),
      );

      expect(after.dairies.single.issues.single.issuedAt, issued);
      expect(after.dairies.single.issues.single.expiresAt, expires);
    });

    test('an empty file reads as an empty register', () {
      expect(Register.fromJson('').dairies, isEmpty);
      expect(Register.fromJson('   ').dairies, isEmpty);
    });

    test('a file that is not JSON reads as empty rather than throwing', () {
      expect(Register.fromJson('{half of').dairies, isEmpty);
    });

    test('a row with no code is dropped and the rest kept', () {
      const text = '{"version":1,"dairies":[{"name":"No code"},'
          '{"code":"D001","name":"Fine"}]}';

      expect([for (final d in Register.fromJson(text).dairies) d.code],
          ['D001']);
    });

    test('an issue with no key is dropped and the dairy kept', () {
      const text = '{"version":1,"dairies":[{"code":"D001","name":"A",'
          '"issues":[{"issuedAt":"2027-01-01T00:00:00.000"}]}]}';

      final dairy = Register.fromJson(text).dairies.single;

      expect(dairy.code, 'D001');
      expect(dairy.issues, isEmpty);
    });

    test('issues come back oldest first however they were written', () {
      const text = '{"version":1,"dairies":[{"code":"D001","name":"A",'
          '"issues":['
          '{"issuedAt":"2028-01-01T00:00:00.000",'
          '"expiresAt":"2029-01-01T00:00:00.000","keyText":"b"},'
          '{"issuedAt":"2027-01-01T00:00:00.000",'
          '"expiresAt":"2028-01-01T00:00:00.000","keyText":"a"}]}]}';

      final issues = Register.fromJson(text).dairies.single.issues;

      expect([for (final i in issues) i.keyText], ['a', 'b']);
    });

    test('money paid is added up across every licence', () {
      final register = Register([
        _dairy('D001', issues: [_issue(paid: 2400), _issue(paid: 2400)]),
        _dairy('D002', issues: [_issue(paid: 1200)]),
      ]);

      expect(register.paidInAll, 6000);
    });
  });
}
