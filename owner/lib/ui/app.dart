/// The owner app: signing in to the head office, changing a temporary password, then the pages in a shell (a side
/// rail on a PC or tablet, a bottom bar on a phone).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:phoebix_ui_kit/words.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../api.dart';
import '../state.dart';
import 'alerts.dart';
import 'dashboard.dart';
import 'products.dart';
import 'sales.dart';
import 'staff.dart';
import 'stock.dart';
import 'transfers.dart';
import 'words.dart';

class OwnerApp extends StatelessWidget {
  const OwnerApp({required this.state, this.compact = false, super.key});

  final OwnerState state;

  /// The phone look (see phoebixTheme).
  final bool compact;

  @override
  Widget build(BuildContext context) => OwnerScope(
        state: state,
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) => MaterialApp(
            title: 'Phoebix Owner',
            debugShowCheckedModeBanner: false,
            theme: phoebixTheme(compact: compact),
            locale: Locale(state.language),
            supportedLocales: L.supportedLocales,
            localizationsDelegates: const [L.delegate, KitL.delegate, ...GlobalMaterialLocalizations.delegates],
            home: const _Gate(),
          ),
        ),
      );
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context);
    if (!state.signedIn) {
      // Signed out from a page opened over the shell (a branch, the password): close it too.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      });
      return const SignInPage();
    }
    if (state.mustChange) return const PasswordPage();
    return const Shell();
  }
}

/// A narrow card in the middle of the screen, for signing in and changing the password.
class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Panel(
                child: AutofillGroup(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('Phoebix Owner', style: TextStyles.muted),
                  Text(title, style: TextStyles.h1),
                  gap(context, 16),
                  ...children,
                ])),
              ),
            ),
          ),
        ),
      );
}

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  late final OwnerState _state = OwnerScope.of(context, listen: false);
  late final _server = TextEditingController(text: _state.server);
  final _username = TextEditingController();
  final _password = TextEditingController();
  var _busy = false;
  String _error = '';

  @override
  void dispose() {
    _server.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await _state.signIn(_server.text, _username.text, _password.text);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = shownError(context, error.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Served by the head office itself (the web build at /owner/): its address is known.
    final fromServer = webServer().isNotEmpty && _state.server == webServer();
    return _Card(title: context.l.signIn, children: [
      if (_state.notice.isNotEmpty) ...[ErrorNote(_state.notice), gap(context, 8)],
      if (!fromServer) ...[
        TextField(
          controller: _server,
          decoration: InputDecoration(labelText: context.l.headOfficeAddress, hintText: 'https://hq.example.com'),
          keyboardType: TextInputType.url,
          autofillHints: const [AutofillHints.url],
        ),
        gap(context, 12),
      ],
      TextField(
        controller: _username,
        decoration: InputDecoration(labelText: context.l.username),
        autofillHints: const [AutofillHints.username],
        textInputAction: TextInputAction.next,
      ),
      gap(context, 12),
      TextField(
        controller: _password,
        decoration: InputDecoration(labelText: context.l.password),
        obscureText: true,
        autofillHints: const [AutofillHints.password],
        onSubmitted: (_) => _busy ? null : _signIn(),
      ),
      if (_error.isNotEmpty) ...[gap(context, 12), ErrorNote(_error)],
      gap(context, 16),
      FilledButton(onPressed: _busy ? null : _signIn, child: Text(_busy ? context.l.signingIn : context.l.signIn)),
      gap(context, 12),
      Text(context.l.vasistaTechGivesYouYourUsername, style: TextStyles.small),
    ]);
  }
}

class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});

  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  late final OwnerState _state = OwnerScope.of(context, listen: false);
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  var _busy = false;
  String _error = '';

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _change() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await _state.changePassword(_current.text, _next.text, _repeat.text);
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
        toast(context, context.l.passwordChanged);
      }
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        await _state.sessionEnded();
        return;
      }
      if (mounted) setState(() => _error = shownError(context, error.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = _state.mustChange;
    Widget field(TextEditingController controller, String label) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(controller: controller, decoration: InputDecoration(labelText: label), obscureText: true,
              autofillHints: [label.startsWith(context.l.current) ? AutofillHints.password : AutofillHints.newPassword]),
        );
    return _Card(title: first ? context.l.chooseYourPassword : context.l.changePassword, children: [
      if (first) ...[
        Text(context.l.youSignedInWithATemporary,
            style: TextStyles.muted),
        gap(context, 12),
      ],
      field(_current, first ? context.l.currentTemporaryPassword : context.l.currentPassword),
      field(_next, context.l.newPassword),
      field(_repeat, context.l.newPasswordAgain),
      if (_error.isNotEmpty) ...[ErrorNote(_error), gap(context, 12)],
      FilledButton(onPressed: _busy ? null : _change, child: Text(context.l.changePassword)),
      gap(context, 8),
      TextButton(
        onPressed: _busy ? null : () => first ? _state.signOut() : Navigator.of(context).pop(),
        child: Text(first ? context.l.signOut : context.l.cancel),
      ),
    ]);
  }
}

class _Destination {
  const _Destination(this.label, this.icon, this.page);

  /// The page's name, in the given words.
  final String Function(L l) label;
  final IconData icon;
  final Widget page;
}

final _destinations = [
  _Destination((l) => l.dashboard, Icons.dashboard_outlined, DashboardPage()),
  _Destination((l) => l.stock, Icons.inventory_2_outlined, StockPage()),
  _Destination((l) => l.sales, Icons.bar_chart, SalesPage()),
  _Destination((l) => l.transfers, Icons.local_shipping_outlined, TransfersPage()),
  _Destination((l) => l.products, Icons.medication_outlined, ProductsPage()),
  _Destination((l) => l.staff, Icons.badge_outlined, StaffPage()),
];

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

/// How often the shell asks for new alerts while the app is open.
const alertsEvery = Duration(minutes: 1);

class _ShellState extends State<Shell> {
  var _index = 0;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  /// Alerts are the rail's last entry on a PC or tablet; on a phone, a bell over the page.
  static final _alerts = _destinations.length;

  @override
  void initState() {
    super.initState();
    final state = OwnerScope.of(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) => state.refreshAlerts());
    _timer = Timer.periodic(alertsEvery, (_) => state.refreshAlerts());
    _lifecycle = AppLifecycleListener(onResume: state.refreshAlerts);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  Widget _bell(int unread, {required bool selected}) => Badge.count(
        count: unread,
        isLabelVisible: unread > 0,
        child: Icon(selected ? Icons.notifications : Icons.notifications_outlined),
      );

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context);
    final user = state.user ?? const <String, Object?>{};
    final words = L.of(context);
    final account = PopupMenuButton<String>(
      tooltip: context.l.account,
      icon: const Icon(Icons.account_circle_outlined),
      onSelected: (choice) async {
        if (choice == 'password') {
          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PasswordPage()));
        } else if (choice == 'signout') {
          await state.signOut();
        } else if (choice == 'language') {
          await state.setLanguage(state.language == 'te' ? 'en' : 'te');
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(enabled: false, child: Text('${user.str('name')} (${user.str('role')})')),
        PopupMenuItem(value: 'password', child: Text(words.changePassword)),
        PopupMenuItem(value: 'language', child: Text(words.switchLanguage)),
        PopupMenuItem(value: 'signout', child: Text(words.signOut)),
      ],
    );
    final wide = isWide(context);
    final index = wide || _index < _alerts ? _index : 0;
    // The alerts page is built only while it is shown: opening it marks the alerts seen.
    final pages = IndexedStack(index: index, children: [
      for (final d in _destinations) d.page,
      if (wide && index == _alerts) const AlertsPage() else const SizedBox.shrink(),
    ]);
    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(state.orgName.isEmpty ? 'Phoebix' : state.orgName, style: TextStyles.h2),
            ),
            trailing: Expanded(child: Align(alignment: Alignment.bottomCenter,
                child: Padding(padding: const EdgeInsets.only(bottom: 12), child: account))),
            destinations: [
              for (final d in _destinations) NavigationRailDestination(icon: Icon(d.icon), label: Text(d.label(context.l))),
              NavigationRailDestination(icon: _bell(state.unread, selected: false),
                  selectedIcon: _bell(state.unread, selected: true), label: Text(context.l.alerts)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: pages),
        ]),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(_destinations[index].label(context.l)), actions: [
        IconButton(
          tooltip: state.unread == 0 ? context.l.alerts : context.l.alertsNew(state.unread),
          icon: _bell(state.unread, selected: false),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => Scaffold(appBar: AppBar(title: Text(context.l.alerts)), body: const AlertsPage()))),
        ),
        account,
      ]),
      body: pages,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [for (final d in _destinations) NavigationDestination(icon: Icon(d.icon), label: d.label(context.l))],
      ),
    );
  }
}
