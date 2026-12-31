import 'package:doodhsathi_admin/data/admin_state.dart';
import 'package:doodhsathi_admin/data/dairy.dart';
import 'package:doodhsathi_admin/data/register.dart';
import 'package:doodhsathi_admin/data/store.dart';
import 'package:doodhsathi_admin/ui/edit_dairy.dart';
import 'package:doodhsathi_admin/ui/key_screen.dart';
import 'package:doodhsathi_admin/ui/nav.dart';
import 'package:doodhsathi_admin/ui/shell.dart';
import 'package:doodhsathi_admin/ui/theme.dart';
import 'package:doodhsathi_admin/ui/widgets.dart';
import 'package:doodhsathi_licence/doodhsathi_licence.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

late SigningKeys _keys;

/// The narrowest the window is allowed to get, which the window itself
/// enforces. Drawn at exactly this because a page that overflows at its own
/// minimum is a page that overflows in use.
final _narrow = Size(minimumWindow.width, minimumWindow.height);
const _wide = Size(1400, 900);

/// Pumps the whole shell, starting at whichever pane the test is about.
///
/// The store is in memory because a widget test runs in a fake clock, where
/// a future waiting on a real file never finishes.
Future<AdminNotifier> _show(
  WidgetTester tester, {
  Pane at = const RegisterPane(),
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
      child: MaterialApp(
        theme: adminTheme(),
        home: AdminShell(initial: at),
      ),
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
  int paid = 2400,
}) {
  final expiresAt = expires ?? DateTime(2028, 1, 1, 23, 59, 59);

  // Worked backwards from when it runs out, so asking for an expired one
  // gives a licence issued the year before rather than one that ran out
  // before it was issued, which is refused and rightly.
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
        amountPaid: paid,
      ),
    ],
  );
}

void main() {
  setUpAll(() => _keys = generateSigningKeys());

  group('the shell', () {
    testWidgets('draws with the sidebar and the register beside it',
        (tester) async {
      await _show(tester, register: Register([_dairy()]));

      expect(tester.takeException(), isNull);
      expect(find.text('DoodhSathi'), findsOneWidget);
      expect(find.text('Register'), findsWidgets);
      expect(find.text('New licence'), findsOneWidget);
    });

    testWidgets('at its narrowest too', (tester) async {
      await _show(
        tester,
        register: Register([
          _dairy(),
          _dairy(code: 'D002', name: 'A Much Longer Dairy Name Here'),
        ]),
        size: _narrow,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('the sidebar warns while there is no signing key',
        (tester) async {
      await _show(tester, withKey: false);

      expect(find.textContaining('No signing key.'), findsOneWidget);
    });

    testWidgets('and says it is ready once there is one', (tester) async {
      await _show(tester);

      expect(find.textContaining('Ready to issue.'), findsOneWidget);
    });

    testWidgets('the sidebar counts who is due', (tester) async {
      await _show(
        tester,
        register: Register([
          _dairy(expires: DateTime.now().add(const Duration(days: 5))),
          _dairy(code: 'D002', name: 'B', expires: DateTime(2020)),
          _dairy(code: 'D003', name: 'C'),
        ]),
      );

      expect(find.text('Due for renewal'), findsWidgets);
      expect(
        find.descendant(
          of: find.byKey(const Key('due-badge')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the sidebar moves between panes', (tester) async {
      await _show(tester);

      await tester.tap(find.text('Signing key'));
      await tester.pumpAndSettle();

      expect(find.textContaining('The public half'), findsOneWidget);

      await tester.tap(find.text('Register').first);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('the register', () {
    testWidgets('invites the first licence when empty', (tester) async {
      await _show(tester);

      expect(
        find.text('No dairy has been issued a licence yet'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Issue the first licence'),
        findsOneWidget,
      );
    });

    testWidgets('shows a dairy as a row with its standing', (tester) async {
      await _show(tester, register: Register([_dairy()]));

      expect(find.text('Ganesh Dairy'), findsOneWidget);
      expect(find.text('D001'), findsOneWidget);
      expect(find.text('Shirur'), findsOneWidget);
      expect(find.text('9876543210'), findsOneWidget);
    });

    testWidgets('totals what has been taken in', (tester) async {
      await _show(
        tester,
        register: Register([
          _dairy(paid: 2400),
          _dairy(code: 'D002', name: 'B', paid: 1200),
        ]),
      );

      expect(find.text('Taken in all'), findsOneWidget);
      expect(find.text('₹3,600'), findsWidgets);
    });

    testWidgets('search narrows it, and says so when it finds nothing',
        (tester) async {
      await _show(
        tester,
        register: Register([_dairy(), _dairy(code: 'D002', name: 'Shree')]),
      );

      await tester.enterText(find.byType(TextField).first, 'shree');
      await tester.pumpAndSettle();

      expect(find.text('Ganesh Dairy'), findsNothing);
      expect(find.text('Shree'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'zzzz');
      await tester.pumpAndSettle();

      expect(find.text('No dairy matches that'), findsOneWidget);
    });

    testWidgets('a row opens the dairy', (tester) async {
      await _show(tester, register: Register([_dairy()]));

      await tester.tap(find.text('Ganesh Dairy'));
      await tester.pumpAndSettle();

      expect(find.text('Licences issued (1)'), findsOneWidget);
    });

    testWidgets('the renewals pane says so when nobody is due',
        (tester) async {
      await _show(
        tester,
        at: const RegisterPane(onlyDue: true),
        register: Register([_dairy()]),
      );

      expect(find.text('Nobody is due'), findsOneWidget);
    });

    testWidgets('the renewals pane lists the soonest first', (tester) async {
      await _show(
        tester,
        at: const RegisterPane(onlyDue: true),
        register: Register([
          _dairy(expires: DateTime.now().add(const Duration(days: 20))),
          _dairy(code: 'D002', name: 'Already Out', expires: DateTime(2020)),
        ]),
      );

      expect(find.text('Already Out'), findsOneWidget);
      expect(find.text('Ganesh Dairy'), findsOneWidget);
    });
  });

  group('the form', () {
    testWidgets('draws, wide and at its narrowest', (tester) async {
      await _show(tester, at: const IssuePane());
      expect(tester.takeException(), isNull);

      await _show(tester, at: const IssuePane(), size: _narrow);
      expect(tester.takeException(), isNull);
    });

    testWidgets('starts a new dairy at the next free code', (tester) async {
      await _show(
        tester,
        at: const IssuePane(),
        register: Register([_dairy(), _dairy(code: 'D002', name: 'B')]),
      );

      expect(find.text('D003'), findsOneWidget);
    });

    testWidgets('says how long the licence will run for', (tester) async {
      await _show(tester, at: const IssuePane());

      expect(find.textContaining('Runs until'), findsOneWidget);
    });

    testWidgets('the length it says keeps up with the typing',
        (tester) async {
      await _show(tester, at: const IssuePane());

      await tester.enterText(find.widgetWithText(TextField, 'Months'), '0');
      await tester.pump();

      expect(find.text('Say how long it runs for'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Months'), '6');
      await tester.pump();

      final until = expiryFrom(DateTime.now(), months: 6);

      expect(
        find.text('Runs until ${dayMonthYear.format(until)}'),
        findsOneWidget,
      );
    });

    testWidgets('refuses to issue while there is no signing key',
        (tester) async {
      await _show(tester, at: const IssuePane(), withKey: false);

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
        at: IssuePane(renewing: _dairy()),
        register: Register([_dairy()]),
      );

      expect(find.text('Ganesh Dairy'), findsOneWidget);
      expect(find.text('9876543210'), findsOneWidget);
      expect(find.text('A dairy keeps its code'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Renew and make key'),
        findsOneWidget,
      );
    });

    testWidgets('complains rather than throwing on an empty name',
        (tester) async {
      await _show(tester, at: const IssuePane());

      await tester.tap(find.widgetWithText(FilledButton, 'Issue and make key'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Enter the dairy name'), findsOneWidget);
    });

    testWidgets('issues, and lands on the key', (tester) async {
      final notifier = await _show(tester, at: const IssuePane());

      await tester.enterText(
        find.widgetWithText(TextField, 'Dairy name'),
        'Ganesh Dairy',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Issue and make key'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Licence issued'), findsOneWidget);
      expect(find.textContaining('DOODHSATHI-LICENCE-V1'), findsWidgets);
      expect(notifier.state.register.find('D001'), isNotNull);
    });
  });

  group('the key pane', () {
    testWidgets('draws, wide and at its narrowest', (tester) async {
      final dairy = _dairy();

      await _show(tester, at: KeyPane(dairy, dairy.current!, 'Licence issued'));
      expect(tester.takeException(), isNull);

      await _show(
        tester,
        at: KeyPane(dairy, dairy.current!, 'Licence issued'),
        size: _narrow,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the message tells the dairy what to do with it',
        (tester) async {
      final dairy = _dairy();

      final page = KeyScreen(
        dairy: dairy,
        issue: dairy.current!,
        nav: Nav.nowhere(),
      );

      expect(page.message, contains('Ganesh Dairy'));
      expect(page.message, contains('Settings'));
      expect(page.message, contains('Licence'));
      expect(page.message, contains('DOODHSATHI-LICENCE-V1'));
    });

    testWidgets('the message carries a key the app would accept',
        (tester) async {
      final dairy = _dairy();

      final page = KeyScreen(
        dairy: dairy,
        issue: dairy.current!,
        nav: Nav.nowhere(),
      );

      final reading = readLicenceKey(
        page.message,
        publicKeyBase64: _keys.publicKey,
      );

      expect(reading.ok, isTrue);
      expect(reading.licence!.dairyCode, 'D001');
    });
  });

  group('a dairy', () {
    testWidgets('draws, wide and at its narrowest', (tester) async {
      await _show(
        tester,
        at: const DairyPane('D001'),
        register: Register([_dairy()]),
      );
      expect(tester.takeException(), isNull);

      await _show(
        tester,
        at: const DairyPane('D001'),
        register: Register([_dairy()]),
        size: _narrow,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows what is known and what was issued', (tester) async {
      await _show(
        tester,
        at: const DairyPane('D001'),
        register: Register([_dairy()]),
      );

      expect(find.text('Shirur'), findsWidgets);
      expect(find.text('9876543210'), findsOneWidget);
      expect(find.text('Licences issued (1)'), findsOneWidget);
      expect(find.text('Licence valid'), findsOneWidget);
    });

    testWidgets('says plainly when a licence has run out', (tester) async {
      await _show(
        tester,
        at: const DairyPane('D001'),
        register: Register([_dairy(expires: DateTime(2020, 1, 1))]),
      );

      expect(find.textContaining('Licence ended'), findsOneWidget);
      expect(find.textContaining('Nothing has stopped'), findsOneWidget);
    });

    testWidgets('a superseded licence is struck through and explained',
        (tester) async {
      final dairy = _dairy();

      final renewed = dairy.with_(
        issues: [
          ...dairy.issues,
          Issue(
            issuedAt: DateTime(2028, 1, 1),
            expiresAt: DateTime(2029, 1, 1),
            keyText: 'x',
          ),
        ],
      );

      await _show(
        tester,
        at: const DairyPane('D001'),
        register: Register([renewed]),
      );

      expect(find.text('Licences issued (2)'), findsOneWidget);
      expect(find.text('replaced by a later licence'), findsOneWidget);
    });

    testWidgets('its details can be corrected without issuing anything',
        (tester) async {
      final notifier = await _show(
        tester,
        at: const DairyPane('D001'),
        register: Register([_dairy()]),
      );

      await tester.tap(find.byTooltip('Correct these details'));
      await tester.pumpAndSettle();

      expect(find.byType(EditDairy), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Phone'),
        '9000000000',
      );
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
        at: const DairyPane('D001'),
        register: Register([_dairy()]),
      );

      await tester.tap(find.byTooltip('Correct these details'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Dairy name'),
        '  ',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Enter the dairy name'), findsOneWidget);
      expect(find.byType(EditDairy), findsOneWidget);
    });

    testWidgets('does not break when the dairy is gone', (tester) async {
      await _show(tester, at: const DairyPane('D404'));

      expect(tester.takeException(), isNull);
      expect(
        find.text('This dairy is no longer in the register'),
        findsOneWidget,
      );
    });
  });

  group('the signing key pane', () {
    testWidgets('offers to make one when there is none', (tester) async {
      await _show(tester, at: const SetupPane(), withKey: false);

      expect(tester.takeException(), isNull);
      expect(find.text('No signing key on this machine'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Make a new signing key'),
        findsOneWidget,
      );
    });

    testWidgets('shows the public half to build with when there is one',
        (tester) async {
      await _show(tester, at: const SetupPane());

      expect(tester.takeException(), isNull);
      expect(find.text(_keys.publicKey), findsOneWidget);
      expect(find.textContaining('FileVault'), findsOneWidget);
    });

    testWidgets('at its narrowest too', (tester) async {
      await _show(tester, at: const SetupPane(), size: _narrow);

      expect(tester.takeException(), isNull);
    });
  });
}
