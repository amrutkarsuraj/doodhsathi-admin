import 'package:doodhsathi_admin/data/admin_state.dart';
import 'package:doodhsathi_admin/data/dairy.dart';
import 'package:doodhsathi_admin/data/register.dart';
import 'package:doodhsathi_admin/data/store.dart';
import 'package:doodhsathi_admin/ui/dairy_screen.dart';
import 'package:doodhsathi_admin/ui/edit_dairy.dart';
import 'package:doodhsathi_admin/ui/home_screen.dart';
import 'package:doodhsathi_admin/ui/issue_screen.dart';
import 'package:doodhsathi_admin/ui/key_screen.dart';
import 'package:doodhsathi_admin/ui/look.dart';
import 'package:doodhsathi_admin/ui/setup_screen.dart';
import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

late SigningKeys _keys;

/// Narrow enough that anything laid out in an unyielding Row shows it.
///
/// The app this tool belongs to shipped a page that threw on a window this
/// size, and no test saw it because no test drew the page. These do.
const _narrow = Size(620, 800);
const _wide = Size(1280, 900);

Future<AdminNotifier> _show(
  WidgetTester tester,
  Widget page, {
  Register register = const Register.empty(),
  bool withKey = true,
  Size size = _wide,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final notifier = AdminNotifier(
    store: MemoryStore(
      register: register,
      signingKey: withKey ? _keys.privateKey : null,
    ),
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [adminProvider.overrideWith((ref) => notifier)],
      child: MaterialApp(theme: adminTheme(), home: page),
    ),
  );

  await notifier.ready;
  await tester.pumpAndSettle();

  return notifier;
}

Dairy _dairy({
  String code = 'D001',
  String name = 'Ganesh Dairy',
  DateTime? expires,
}) {
  final expiresAt = expires ?? DateTime(2028, 1, 1, 23, 59, 59);

  // Worked backwards from when it runs out, so that asking for an expired
  // one gives a licence issued the year before rather than one that ran
  // out before it was issued, which is refused and rightly.
  final licence = Licence(
    dairyCode: code,
    dairyName: name,
    issuedAt: DateTime(expiresAt.year - 1, expiresAt.month, expiresAt.day),
    expiresAt: expiresAt,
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

  group('the register', () {
    testWidgets('draws when there is nothing in it', (tester) async {
      await _show(tester, const HomeScreen());

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Nothing issued yet'), findsOneWidget);
    });

    testWidgets('lists a dairy with its standing', (tester) async {
      await _show(tester, const HomeScreen(), register: Register([_dairy()]));

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Ganesh Dairy'), findsWidgets);
    });

    testWidgets('on a narrow window too', (tester) async {
      await _show(
        tester,
        const HomeScreen(),
        register: Register([_dairy(), _dairy(code: 'D002', name: 'B Dairy')]),
        size: _narrow,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('says so when there is no signing key', (tester) async {
      await _show(tester, const HomeScreen(), withKey: false);

      expect(find.text('No signing key'), findsOneWidget);
    });

    testWidgets('and says nothing about it when there is one', (tester) async {
      await _show(tester, const HomeScreen());

      expect(find.text('No signing key'), findsNothing);
    });
  });

  group('the form', () {
    testWidgets('draws, wide and narrow', (tester) async {
      await _show(tester, const IssueScreen());
      expect(tester.takeException(), isNull);

      await _show(tester, const IssueScreen(), size: _narrow);
      expect(tester.takeException(), isNull);
    });

    testWidgets('starts a new dairy at the next free code', (tester) async {
      await _show(
        tester,
        const IssueScreen(),
        register: Register([_dairy(), _dairy(code: 'D002', name: 'B')]),
      );

      expect(find.text('D003'), findsOneWidget);
    });

    testWidgets('refuses to issue while there is no signing key',
        (tester) async {
      await _show(tester, const IssueScreen(), withKey: false);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Issue and make key'),
      );

      expect(button.onPressed, isNull);
      expect(find.textContaining('No signing key is set up'), findsOneWidget);
    });

    testWidgets('a renewal arrives filled in and keeps the code',
        (tester) async {
      await _show(
        tester,
        IssueScreen(renewing: _dairy()),
        register: Register([_dairy()]),
      );

      expect(find.text('Ganesh Dairy'), findsOneWidget);
      expect(find.text('9876543210'), findsOneWidget);
      expect(find.text('A dairy keeps its code'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Renew and make key'),
          findsOneWidget);
    });

    testWidgets('complains rather than throwing on an empty name',
        (tester) async {
      await _show(tester, const IssueScreen());

      await tester.enterText(find.byType(TextField).at(1), '');
      await tester.tap(find.widgetWithText(FilledButton, 'Issue and make key'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Enter the dairy name'), findsOneWidget);
    });

    testWidgets('issues, and lands on the key', (tester) async {
      await _show(tester, const IssueScreen());

      await tester.enterText(find.byType(TextField).at(1), 'Ganesh Dairy');
      await tester.tap(find.widgetWithText(FilledButton, 'Issue and make key'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Licence issued'), findsOneWidget);
      expect(find.textContaining('DOODHSATHI-LICENCE-V1'), findsWidgets);
    });
  });

  group('the key page', () {
    testWidgets('draws, wide and narrow', (tester) async {
      final dairy = _dairy();

      await _show(tester, KeyScreen(dairy: dairy, issue: dairy.current!));
      expect(tester.takeException(), isNull);

      await _show(
        tester,
        KeyScreen(dairy: dairy, issue: dairy.current!),
        size: _narrow,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the message tells the dairy what to do with it',
        (tester) async {
      final dairy = _dairy();
      final page = KeyScreen(dairy: dairy, issue: dairy.current!);

      expect(page.message, contains('Ganesh Dairy'));
      expect(page.message, contains('Settings'));
      expect(page.message, contains('Licence'));
      expect(page.message, contains('DOODHSATHI-LICENCE-V1'));
    });

    testWidgets('the message carries a key the app would accept',
        (tester) async {
      final dairy = _dairy();
      final page = KeyScreen(dairy: dairy, issue: dairy.current!);

      final reading = readLicenceKey(
        page.message,
        publicKeyBase64: _keys.publicKey,
      );

      expect(reading.ok, isTrue);
      expect(reading.licence!.dairyCode, 'D001');
    });
  });

  group('a dairy', () {
    testWidgets('draws, wide and narrow', (tester) async {
      await _show(
        tester,
        const DairyScreen('D001'),
        register: Register([_dairy()]),
      );
      expect(tester.takeException(), isNull);

      await _show(
        tester,
        const DairyScreen('D001'),
        register: Register([_dairy()]),
        size: _narrow,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows what is known and what was issued', (tester) async {
      await _show(
        tester,
        const DairyScreen('D001'),
        register: Register([_dairy()]),
      );

      expect(find.text('Shirur'), findsOneWidget);
      expect(find.text('9876543210'), findsOneWidget);
      expect(find.text('Licences issued (1)'), findsOneWidget);
    });

    testWidgets('says plainly when a licence has run out', (tester) async {
      await _show(
        tester,
        const DairyScreen('D001'),
        register: Register([_dairy(expires: DateTime(2020, 1, 1))]),
      );

      expect(find.textContaining('Licence ended'), findsOneWidget);
    });

    testWidgets('its details can be corrected without issuing anything',
        (tester) async {
      final notifier = await _show(
        tester,
        const DairyScreen('D001'),
        register: Register([_dairy()]),
      );

      await tester.tap(find.byTooltip('Correct these details'));
      await tester.pumpAndSettle();

      expect(find.byType(EditDairy), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(1), '9000000000');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(notifier.state.register.find('D001')!.contact, '9000000000');

      // Nothing was sent, so nothing was issued.
      expect(notifier.state.register.find('D001')!.issues, hasLength(1));
    });

    testWidgets('correcting it to an empty name is refused', (tester) async {
      await _show(
        tester,
        const DairyScreen('D001'),
        register: Register([_dairy()]),
      );

      await tester.tap(find.byTooltip('Correct these details'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '  ');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Enter the dairy name'), findsOneWidget);
      expect(find.byType(EditDairy), findsOneWidget);
    });

    testWidgets('does not break when the dairy is gone', (tester) async {
      await _show(tester, const DairyScreen('D404'));

      expect(tester.takeException(), isNull);
      expect(find.textContaining('no longer in the register'), findsOneWidget);
    });
  });

  group('the signing key page', () {
    testWidgets('offers to make one when there is none', (tester) async {
      await _show(tester, const SetupScreen(), withKey: false);

      expect(tester.takeException(), isNull);
      expect(find.text('No signing key on this machine.'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Make a new signing key'),
          findsOneWidget);
    });

    testWidgets('shows the public half to build with when there is one',
        (tester) async {
      await _show(tester, const SetupScreen());

      expect(tester.takeException(), isNull);
      expect(find.text(_keys.publicKey), findsOneWidget);
      expect(find.textContaining('FileVault'), findsOneWidget);
    });

    testWidgets('on a narrow window too', (tester) async {
      await _show(tester, const SetupScreen(), size: _narrow);

      expect(tester.takeException(), isNull);
    });
  });
}
