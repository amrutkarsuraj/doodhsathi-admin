import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/admin_state.dart';
import '../data/dairy.dart';
import 'dairy_screen.dart';
import 'issue_screen.dart';
import 'key_screen.dart';
import 'nav.dart';
import 'register_screen.dart';
import 'setup_screen.dart';
import 'theme.dart';
import 'widgets.dart';

/// Which pane is showing.
sealed class Pane {
  const Pane();
}

class RegisterPane extends Pane {
  const RegisterPane({this.onlyDue = false});

  /// The same page, narrowed to who is due for renewal.
  final bool onlyDue;
}

class DairyPane extends Pane {
  const DairyPane(this.code);

  final String code;
}

class IssuePane extends Pane {
  const IssuePane({this.renewing});

  final Dairy? renewing;
}

class KeyPane extends Pane {
  const KeyPane(this.dairy, this.issue, this.heading);

  final Dairy dairy;
  final Issue issue;
  final String heading;
}

class SetupPane extends Pane {
  const SetupPane();
}

/// The window: a sidebar that stays put, and a pane that changes.
///
/// One Navigator would have worked, but then the sidebar would scroll away
/// with the page and there would be no telling, from the sidebar, which
/// pane was open.
class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key, this.initial = const RegisterPane()});

  /// For a test that wants to start somewhere other than the register.
  final Pane initial;

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  late final List<Pane> _trail = [widget.initial];

  Pane get _view => _trail.last;

  void _go(Pane view, {bool replace = false}) => setState(() {
    if (replace && _trail.length > 1) _trail.removeLast();

    // Switching between the two top-level panes is not going deeper, so the
    // way back does not fill up with them.
    if (view is RegisterPane || view is SetupPane) {
      _trail
        ..clear()
        ..add(view);

      return;
    }

    _trail.add(view);
  });

  void _back() => setState(() {
    if (_trail.length > 1) _trail.removeLast();
  });

  late final Nav _nav = Nav(
    openRegister: () => _go(const RegisterPane()),
    openRenewals: () => _go(const RegisterPane(onlyDue: true)),
    openDairy: (code) => _go(DairyPane(code)),
    openIssue: ({renewing}) => _go(IssuePane(renewing: renewing)),
    openKey: (dairy, issue, {heading = 'Licence'}) =>
        _go(KeyPane(dairy, issue, heading), replace: true),
    openSetup: () => _go(const SetupPane()),
    back: _back,
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminProvider);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): () =>
            _nav.openIssue(),
        const SingleActivator(LogicalKeyboardKey.escape): _back,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Sidebar(
                view: _view,
                nav: _nav,
                due: state.register.dueForRenewal().length,
                readyToIssue: state.readyToIssue,
              ),
              Expanded(
                child: !state.loaded
                    ? const Center(child: CircularProgressIndicator())
                    : _pane(state.trouble),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pane(String? trouble) {
    final view = _view;

    final page = switch (view) {
      RegisterPane() => RegisterScreen(nav: _nav, onlyDue: view.onlyDue),
      DairyPane() => DairyScreen(view.code, nav: _nav),
      IssuePane() => IssueScreen(nav: _nav, renewing: view.renewing),
      KeyPane() => KeyScreen(
        dairy: view.dairy,
        issue: view.issue,
        heading: view.heading,
        nav: _nav,
      ),
      SetupPane() => SetupScreen(nav: _nav),
    };

    if (trouble == null) return page;

    // A disk that will not answer is said at the top of whatever page is
    // open, not swallowed. This tool is a file; if the file is wrong,
    // nothing else on the screen can be trusted.
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.l, Gap.m, Gap.l, 0),
          child: Trouble(trouble),
        ),
        Expanded(child: page),
      ],
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.view,
    required this.nav,
    required this.due,
    required this.readyToIssue,
  });

  final Pane view;
  final Nav nav;
  final int due;
  final bool readyToIssue;

  @override
  Widget build(BuildContext context) => Container(
    width: 232,
    color: Brand.sidebar,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Gap.xl),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DoodhSathi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Licences',
                style: TextStyle(color: Brand.sidebarInk, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: Gap.l),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.m),
          child: FilledButton.icon(
            onPressed: () => nav.openIssue(),
            icon: const Icon(Icons.add, size: 19),
            label: const Text('New licence'),
            style: FilledButton.styleFrom(
              backgroundColor: Brand.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(42),
            ),
          ),
        ),
        const SizedBox(height: Gap.l),
        _item(
          icon: Icons.list_alt_outlined,
          label: 'Register',
          chosen: view is RegisterPane && !(view as RegisterPane).onlyDue,
          onTap: nav.openRegister,
        ),
        _item(
          icon: Icons.alarm_outlined,
          label: 'Due for renewal',
          chosen: view is RegisterPane && (view as RegisterPane).onlyDue,
          badge: due == 0 ? null : '$due',
          onTap: nav.openRenewals,
        ),
        _item(
          icon: Icons.vpn_key_outlined,
          label: 'Signing key',
          chosen: view is SetupPane,
          warn: !readyToIssue,
          onTap: nav.openSetup,
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            readyToIssue
                ? 'Ready to issue.\n⌘N for a new licence.'
                : 'No signing key.\nNothing can be issued.',
            style: TextStyle(
              color: readyToIssue ? Brand.sidebarInk : Colors.orangeAccent,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _item({
    required IconData icon,
    required String label,
    required bool chosen,
    required VoidCallback onTap,
    String? badge,
    bool warn = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Gap.s + 2, vertical: 2),
    child: Material(
      color: chosen ? Colors.white.withValues(alpha: 0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.s + 4, vertical: 11),
          child: Row(
            children: [
              Icon(
                warn ? Icons.warning_amber_rounded : icon,
                size: 19,
                color: warn
                    ? Colors.orangeAccent
                    : (chosen ? Colors.white : Brand.sidebarInk),
              ),
              const SizedBox(width: Gap.s + 4),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: chosen ? Colors.white : Brand.sidebarInk,
                    fontSize: 14,
                    fontWeight: chosen ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (badge != null)
                Container(
                  key: const Key('due-badge'),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: Brand.warning,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The bar at the top of a pane: where you are, and the way back.
class PaneHeader extends StatelessWidget {
  const PaneHeader({
    super.key,
    required this.title,
    this.note,
    this.onBack,
    this.actions = const [],
  });

  final String title;
  final String? note;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(Gap.l, Gap.l, Gap.l, Gap.m),
    decoration: const BoxDecoration(
      color: Brand.card,
      border: Border(bottom: BorderSide(color: Brand.line)),
    ),
    child: Row(
      children: [
        if (onBack != null) ...[
          IconButton(
            tooltip: 'Back  (Esc)',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: Gap.s),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (note != null) ...[
                const SizedBox(height: 2),
                Text(note!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        ...actions,
      ],
    ),
  );
}
