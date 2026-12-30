import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'register.dart';

/// Where the register and the signing key are kept.
///
/// An interface because a widget test cannot wait for a real file: the test
/// framework runs the body in a fake clock, and a future waiting on the disk
/// in there never completes. So the pages are shown a [MemoryStore] and the
/// disk itself is tested on its own, awake.
abstract class Store {
  Future<Register> readRegister();

  Future<void> writeRegister(Register register);

  /// The signing key, or null when none has been set up yet.
  Future<String?> readSigningKey();

  Future<void> writeSigningKey(String privateKey);

  Future<void> forgetSigningKey();

  /// Where this is, in words, for the setup page to show.
  String get where;
}

/// The real one: a folder on this machine.
///
/// Neither file ever goes in a repository. The register is a customer list
/// and the key is the business: anyone holding the key can issue a licence
/// for any dairy, in your name.
class FileStore implements Store {
  FileStore(this.folder);

  final Directory folder;

  static Future<FileStore> open() async {
    final support = await getApplicationSupportDirectory();
    final folder = Directory('${support.path}/DoodhSathi Admin');

    await folder.create(recursive: true);

    return FileStore(folder);
  }

  File get registerFile => File('${folder.path}/register.json');

  File get keyFile => File('${folder.path}/signing-key.txt');

  Directory get backups => Directory('${folder.path}/backups');

  @override
  String get where => folder.path;

  @override
  Future<Register> readRegister() async {
    if (!registerFile.existsSync()) return const Register.empty();

    return Register.fromJson(await registerFile.readAsString());
  }

  /// Writes the register, keeping one copy per day of what it was before.
  ///
  /// Written to one side and moved into place, so that a crash halfway
  /// through leaves yesterday's register rather than half of today's. The
  /// daily copy is because this file is the only record of who has paid for
  /// what, and a mistake in it may not be noticed for a week.
  @override
  Future<void> writeRegister(Register register) async {
    await _backUpOncePerDay();

    final temporary = File('${registerFile.path}.writing');

    await temporary.writeAsString(register.toJson(), flush: true);
    await temporary.rename(registerFile.path);
  }

  Future<void> _backUpOncePerDay() async {
    if (!registerFile.existsSync()) return;

    final day = DateTime.now().toIso8601String().split('T').first;
    final copy = File('${backups.path}/register-$day.json');

    if (copy.existsSync()) return;

    await backups.create(recursive: true);
    await registerFile.copy(copy.path);
  }

  @override
  Future<String?> readSigningKey() async {
    if (!keyFile.existsSync()) return null;

    final text = (await keyFile.readAsString()).trim();

    return text.isEmpty ? null : text;
  }

  /// Keeps the signing key.
  ///
  /// A file rather than the keychain, which is a deliberate and limited
  /// choice: it is simple, it can be backed up by hand, and it does not
  /// depend on the app being signed.
  ///
  /// What keeps it from other programs is that this app is sandboxed, so
  /// the folder is inside its own container and no other app can reach it.
  /// What keeps it from someone holding the machine is FileVault, and
  /// nothing else — so FileVault must be on, and a copy of the key must be
  /// kept somewhere other than this disk.
  @override
  Future<void> writeSigningKey(String privateKey) async {
    await keyFile.writeAsString('${privateKey.trim()}\n', flush: true);

    // Belt as well as braces, and not relied upon. A sandboxed build may
    // not be able to run chmod at all, and does not need to: its container
    // is already private. An unsandboxed debug run is the case this helps.
    await _onlyMine(keyFile);
  }

  @override
  Future<void> forgetSigningKey() async {
    if (keyFile.existsSync()) await keyFile.delete();
  }

  static Future<void> _onlyMine(File file) async {
    if (!Platform.isMacOS && !Platform.isLinux) return;

    try {
      await Process.run('chmod', ['600', file.path]);
    } catch (_) {
      // Nothing to do about it here. The setup page says what actually
      // protects this file, so a dropped chmod is not silent.
    }
  }
}

/// A store that remembers nothing past this run, for tests and for showing
/// the pages without touching anybody's real register.
class MemoryStore implements Store {
  MemoryStore({Register? register, String? signingKey})
    : _register = register ?? const Register.empty(),
      _key = signingKey;

  Register _register;
  String? _key;

  @override
  String get where => '(nowhere — this is a test)';

  @override
  Future<Register> readRegister() async => _register;

  @override
  Future<void> writeRegister(Register register) async => _register = register;

  @override
  Future<String?> readSigningKey() async => _key;

  @override
  Future<void> writeSigningKey(String privateKey) async =>
      _key = privateKey.trim();

  @override
  Future<void> forgetSigningKey() async => _key = null;
}
