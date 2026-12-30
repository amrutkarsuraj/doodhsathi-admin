import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dairy.dart';
import 'issuing.dart';
import 'register.dart';
import 'store.dart';

/// Everything the tool knows, in one place.
class AdminState {
  const AdminState({
    this.register = const Register.empty(),
    this.signingKey,
    this.loaded = false,
    this.trouble,
  });

  final Register register;

  /// The private half, held in memory only while the tool is open.
  final String? signingKey;

  final bool loaded;

  /// Something that went wrong with the file on disk, to be said out loud
  /// rather than swallowed: this tool's whole job is a file.
  final String? trouble;

  bool get readyToIssue => (signingKey ?? '').isNotEmpty;

  /// The public half to build the app with, worked out from the key held.
  String? get publicKey {
    final key = signingKey;

    if (key == null || key.isEmpty) return null;

    try {
      return publicKeyOf(key);
    } catch (_) {
      return null;
    }
  }

  AdminState with_({
    Register? register,
    String? signingKey,
    bool keyCleared = false,
    bool? loaded,
    String? trouble,
    bool troubleCleared = false,
  }) => AdminState(
    register: register ?? this.register,
    signingKey: keyCleared ? null : (signingKey ?? this.signingKey),
    loaded: loaded ?? this.loaded,
    trouble: troubleCleared ? null : (trouble ?? this.trouble),
  );
}

class AdminNotifier extends StateNotifier<AdminState> {
  /// [store] is for tests, which point it at a folder of their own. Left
  /// out, the tool finds its real folder on this machine.
  AdminNotifier({Store? store}) : _given = store, super(const AdminState()) {
    ready = _load();
  }

  final Store? _given;

  Store? _store;

  /// Awaitable so a test can wait for the first read instead of guessing.
  late final Future<void> ready;

  Future<void> _load() async {
    try {
      final store = _store = _given ?? await FileStore.open();

      final register = await store.readRegister();
      final key = await store.readSigningKey();

      if (!mounted) return;

      state = state.with_(
        register: register,
        signingKey: key,
        loaded: true,
        troubleCleared: true,
      );
    } catch (error) {
      if (!mounted) return;

      state = state.with_(loaded: true, trouble: 'Could not read: $error');
    }
  }

  Future<void> _write(Register register) async {
    // Shown first, written second. The alternative is a list that does not
    // move until the disk answers, on a tool where the disk is a local file
    // and the answer is immediate except when something is wrong with it.
    state = state.with_(register: register, troubleCleared: true);

    try {
      await _store?.writeRegister(register);
    } catch (error) {
      if (!mounted) return;

      state = state.with_(trouble: 'Could not save: $error');
    }
  }

  /// Issues a licence, records it, and returns what to show.
  Future<IssueOutcome> issue(IssueRequest request) async {
    final outcome = issueLicence(
      state.register,
      request,
      privateKey: state.signingKey,
    );

    if (outcome.ok) await _write(outcome.register!);

    return outcome;
  }

  /// Saves what is known about a dairy, without issuing anything.
  Future<String?> saveDairy(Dairy dairy, {required bool isNew}) async {
    final wrong = codeComplaint(
      dairy.code,
      register: state.register,
      allowing: isNew ? null : dairy.code,
    );

    if (wrong != null) return wrong;

    if (dairy.name.trim().isEmpty) return 'Enter the dairy name.';

    await _write(state.register.save(dairy));

    return null;
  }

  Future<void> removeDairy(String code) =>
      _write(state.register.remove(code));

  /// Makes a new signing key pair and keeps the private half.
  ///
  /// Refused when one is already held, because replacing it would leave
  /// every licence already issued unverifiable by an app built with the old
  /// public key — which is every copy already in a dairy's hands.
  Future<String?> makeSigningKey() async {
    if (state.readyToIssue) {
      return 'A signing key is already set up on this machine. Replacing it '
          'would stop every licence already issued from being accepted.';
    }

    return useSigningKey(generateSigningKeys().privateKey);
  }

  /// Takes a signing key that was made elsewhere.
  Future<String?> useSigningKey(String privateKey) async {
    final tidy = privateKey.trim();

    if (tidy.isEmpty) return 'Paste the private key.';

    try {
      publicKeyOf(tidy);
    } catch (_) {
      return 'That is not a signing key. Paste the whole private key, as it '
          'was given to you.';
    }

    try {
      await _store?.writeSigningKey(tidy);
    } catch (error) {
      return 'Could not save the key: $error';
    }

    if (!mounted) return null;

    state = state.with_(signingKey: tidy, troubleCleared: true);

    return null;
  }

  Future<void> forgetSigningKey() async {
    await _store?.forgetSigningKey();

    if (!mounted) return;

    state = state.with_(keyCleared: true);
  }

  /// Where the register and the key are, for the setup page to show.
  String get folder => _store?.where ?? '';
}

final adminProvider = StateNotifierProvider<AdminNotifier, AdminState>(
  (ref) => AdminNotifier(),
);
