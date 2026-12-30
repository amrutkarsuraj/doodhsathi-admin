import 'dart:io';

import 'package:doodhsathi_admin/data/admin_state.dart';
import 'package:doodhsathi_admin/data/dairy.dart';
import 'package:doodhsathi_admin/data/issuing.dart';
import 'package:doodhsathi_admin/data/register.dart';
import 'package:doodhsathi_admin/data/store.dart';
import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter_test/flutter_test.dart';

late SigningKeys _keys;

/// A folder of its own per test, because these touch the real disk. They
/// are plain tests and not widget tests on purpose: a widget test runs in a
/// fake clock, where a future waiting on a file never finishes.
FileStore _store(String named) {
  final folder = Directory.systemTemp.createTempSync(named);

  addTearDown(() {
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  });

  return FileStore(folder);
}

Dairy _dairy({String code = 'D001', String name = 'Ganesh Dairy'}) {
  final licence = Licence(
    dairyCode: code,
    dairyName: name,
    issuedAt: DateTime(2027, 1, 1),
    expiresAt: DateTime(2028, 1, 1, 23, 59, 59),
  );

  return Dairy(
    code: code,
    name: name,
    contact: '9876543210',
    village: 'Shirur',
    issues: [
      Issue(
        issuedAt: licence.issuedAt,
        expiresAt: licence.expiresAt,
        keyText: signLicence(licence, _keys.privateKey),
        amountPaid: 2400,
      ),
    ],
  );
}

void main() {
  setUpAll(() => _keys = generateSigningKeys());

  group('what the tool stores', () {
    test('a register written and read back is the same register', () async {
      final store = _store('admin-round-trip');

      await store.writeRegister(Register([_dairy()]));

      final back = await store.readRegister();

      expect(back.find('D001')!.name, 'Ganesh Dairy');
      expect(back.find('D001')!.issues.single.keyText,
          _dairy().issues.single.keyText);
    });

    test('yesterday is kept when today is written', () async {
      final store = _store('admin-backup');

      await store.writeRegister(Register([_dairy()]));
      await store.writeRegister(const Register.empty());

      final copies = store.backups.listSync();

      expect(copies, hasLength(1));
      expect(
        Register.fromJson(File(copies.single.path).readAsStringSync())
            .find('D001'),
        isNotNull,
      );
    });

    test('the signing key is kept and read back', () async {
      final store = _store('admin-key');

      expect(await store.readSigningKey(), isNull);

      await store.writeSigningKey(_keys.privateKey);

      expect(await store.readSigningKey(), _keys.privateKey);

      await store.forgetSigningKey();

      expect(await store.readSigningKey(), isNull);
    });

    // Checks the extra lock, not the one that matters. In a release build
    // the app is sandboxed and the folder is already private to it; this is
    // what an unsandboxed run, such as this test, gets instead.
    test('the key file is written readable by this account only', () async {
      final store = _store('admin-mode');

      await store.writeSigningKey(_keys.privateKey);

      final mode = store.keyFile.statSync().modeString();

      expect(mode, 'rw-------');
    }, skip: Platform.isWindows ? 'no file modes on Windows' : null);
  });

  group('the state the pages read', () {
    test('it loads what is on disk and says it is ready', () async {
      final store = _store('admin-state');

      await store.writeRegister(Register([_dairy()]));
      await store.writeSigningKey(_keys.privateKey);

      final notifier = AdminNotifier(store: store);

      addTearDown(notifier.dispose);

      await notifier.ready;

      expect(notifier.state.loaded, isTrue);
      expect(notifier.state.readyToIssue, isTrue);
      expect(notifier.state.publicKey, _keys.publicKey);
      expect(notifier.state.register.find('D001'), isNotNull);
    });

    test('issuing writes the register through to disk', () async {
      final store = _store('admin-write');

      await store.writeSigningKey(_keys.privateKey);

      final notifier = AdminNotifier(store: store);

      addTearDown(notifier.dispose);

      await notifier.ready;

      final outcome = await notifier.issue(
        const IssueRequest(code: 'D001', name: 'Ganesh Dairy', months: 12),
      );

      expect(outcome.ok, isTrue);
      expect((await store.readRegister()).find('D001')!.name, 'Ganesh Dairy');
    });

    test('a key made here is kept for next time', () async {
      final store = _store('admin-make');

      final notifier = AdminNotifier(store: store);

      addTearDown(notifier.dispose);

      await notifier.ready;

      expect(await notifier.makeSigningKey(), isNull);
      expect(notifier.state.readyToIssue, isTrue);
      expect(await store.readSigningKey(), notifier.state.signingKey);
    });

    test('a second key is refused, so issued licences keep working',
        () async {
      final store = _store('admin-second');

      await store.writeSigningKey(_keys.privateKey);

      final notifier = AdminNotifier(store: store);

      addTearDown(notifier.dispose);

      await notifier.ready;

      expect(await notifier.makeSigningKey(), contains('already set up'));
      expect(notifier.state.signingKey, _keys.privateKey);
    });

    test('rubbish pasted as a key is refused', () async {
      final store = _store('admin-rubbish');

      final notifier = AdminNotifier(store: store);

      addTearDown(notifier.dispose);

      await notifier.ready;

      expect(await notifier.useSigningKey('hello'), isNotNull);
      expect(notifier.state.readyToIssue, isFalse);
    });
  });
}
