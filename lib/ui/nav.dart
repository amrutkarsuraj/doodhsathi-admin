import '../data/dairy.dart';

/// The ways one page asks for another.
///
/// Passed down rather than reached for through a Navigator, because the
/// sidebar has to stay put while the pane beside it changes, and because a
/// test can then pump one page on its own and see what it asked for.
class Nav {
  const Nav({
    required this.openRegister,
    required this.openRenewals,
    required this.openDairy,
    required this.openIssue,
    required this.openKey,
    required this.openSetup,
    required this.back,
  });

  /// For a test that only wants to draw a page and never follow it anywhere.
  Nav.nowhere()
    : openRegister = _nothing,
      openRenewals = _nothing,
      openDairy = _nothingWith,
      openIssue = _nothingMaybe,
      openKey = _nothingKey,
      openSetup = _nothing,
      back = _nothing;

  final void Function() openRegister;
  final void Function() openRenewals;
  final void Function(String code) openDairy;
  final void Function({Dairy? renewing}) openIssue;
  final void Function(Dairy dairy, Issue issue, {String heading}) openKey;
  final void Function() openSetup;

  /// Where this pane came from. Does nothing at the top.
  final void Function() back;

  static void _nothing() {}
  static void _nothingWith(String _) {}
  static void _nothingMaybe({Dairy? renewing}) {}
  static void _nothingKey(Dairy _, Issue __, {String heading = ''}) {}
}
