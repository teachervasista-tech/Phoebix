/// The signed-in window: the menu (a sidebar on wide screens, a drawer on phones), the visible page, the
/// user's shift, and the desktop keyboard shortcuts.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:phoebix_core/money.dart';
import 'dialogs.dart';
import 'pages/customers.dart';
import 'pages/dashboard.dart';
import 'pages/inventory.dart';
import 'pages/pos.dart';
import 'pages/purchases.dart';
import 'pages/reports.dart';
import 'pages/rewards.dart';
import 'pages/settings.dart';
import 'pages/transfers.dart';
import 'pages/users.dart';
import 'state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'widgets.dart';
import 'words.dart';

/// Key -> action. Global actions are handled here; the rest go to the visible page.
final shortcutActions = <SingleActivator, String>{
  const SingleActivator(LogicalKeyboardKey.f1): 'sale',
  const SingleActivator(LogicalKeyboardKey.f2): 'purchase',
  const SingleActivator(LogicalKeyboardKey.f1, control: true): 'salesReport',
  const SingleActivator(LogicalKeyboardKey.f2, control: true): 'purchaseReport',
  const SingleActivator(LogicalKeyboardKey.space, control: true): 'search',
  const SingleActivator(LogicalKeyboardKey.keyL, control: true): 'shortcuts',
  const SingleActivator(LogicalKeyboardKey.keyS, control: true): 'save',
  const SingleActivator(LogicalKeyboardKey.keyP, control: true): 'print',
  const SingleActivator(LogicalKeyboardKey.keyT, control: true): 'newTab',
  const SingleActivator(LogicalKeyboardKey.keyW, control: true): 'closeTab',
  const SingleActivator(LogicalKeyboardKey.tab, control: true): 'nextTab',
  const SingleActivator(LogicalKeyboardKey.keyS, alt: true): 'subs',
  const SingleActivator(LogicalKeyboardKey.keyI, control: true): 'info',
  const SingleActivator(LogicalKeyboardKey.keyE, alt: true): 'rx',
  const SingleActivator(LogicalKeyboardKey.keyF, alt: true): 'summary',
  const SingleActivator(LogicalKeyboardKey.keyC, alt: true): 'customer',
  const SingleActivator(LogicalKeyboardKey.keyD, alt: true): 'doctor',
  const SingleActivator(LogicalKeyboardKey.f3): 'searchBox',
  const SingleActivator(LogicalKeyboardKey.keyO, control: true): 'import',
  const SingleActivator(LogicalKeyboardKey.enter, control: true): 'addLine',
};

Widget _pageFor(String key) => switch (key) {
      'dashboard' => const DashboardPage(),
      'pos' => const PosPage(),
      'inventory' => const InventoryPage(),
      'customers' => const CustomersPage(),
      'rewards' => const RewardsPage(),
      'reports' => const ReportsPage(),
      'users' => const UsersPage(),
      'purchases' => const PurchasesPage(),
      'settings' => const SettingsPage(),
      'transfers' => const TransfersPage(),
      _ => throw ArgumentError('No page $key'),
    };

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  /// Pages already opened stay alive (so bill tabs and half-typed forms survive switching pages).
  final _opened = <String>[];
  final _scaffold = GlobalKey<ScaffoldState>();

  void _shortcut(AppState state, String action) {
    switch (action) {
      case 'sale':
        if (state.page == 'pos') {
          state.pageShortcut('newTab');
        } else {
          state.open('pos');
        }
      case 'purchase':
        state.open('purchases', action: 'tab', value: 'entry');
      case 'salesReport':
        state.open('reports', action: 'tab', value: 'sales');
      case 'purchaseReport':
        state.open('purchases', action: 'tab', value: 'list');
      case 'search':
        showGlobalSearch(context);
      case 'shortcuts':
        showShortcuts(context);
      default:
        state.pageShortcut(action);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!_opened.contains(state.page)) _opened.add(state.page);
    final wide = isWide(context);
    final current = pages.firstWhere((p) => p.key == state.page);
    final body = IndexedStack(
      index: _opened.indexOf(state.page),
      children: [for (final key in _opened) KeyedSubtree(key: ValueKey(key), child: _pageFor(key))],
    );
    return CallbackShortcuts(
      bindings: {for (final e in shortcutActions.entries) e.key: () => _shortcut(state, e.value)},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          key: _scaffold,
          appBar: wide
              ? null
              : AppBar(
                  title: Text(current.title(context)),
                  actions: [IconButton(icon: const Icon(Icons.search), tooltip: context.l.search,
                      onPressed: () => showGlobalSearch(context))],
                ),
          drawer: wide ? null : Drawer(child: _Menu(onChosen: () => _scaffold.currentState?.closeDrawer())),
          body: wide
              ? Row(children: [
                  const SizedBox(width: 236, child: _Menu()),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ])
              : body,
        ),
      ),
    );
  }
}

/// How many transfers wait for this branch, for the menu ('2 waiting'), or null.
String? _waiting(BuildContext context, Map<String, Object?> summary) {
  final n = [summary['toDispatch'], summary['toReceive']].fold(0, (sum, v) => sum + (v is int ? v : 0));
  return n == 0 ? null : context.l.waiting(n);
}

class _Menu extends StatelessWidget {
  const _Menu({this.onChosen});

  final VoidCallback? onChosen;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final wide = isWide(context);
    final user = state.user ?? const {};
    final shift = state.shift;
    final words = L.of(context);
    Widget item(IconData icon, String label, VoidCallback onTap, {bool selected = false, String? hint}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: ListTile(
            dense: true,
            selected: selected,
            selectedColor: Palette.green,
            selectedTileColor: Palette.greenLight,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            leading: Icon(icon, size: 20),
            title: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w400)),
            trailing: hint != null && wide ? Text(hint, style: TextStyles.small) : null,
            onTap: () {
              onTap();
              onChosen?.call();
            },
          ),
        );
    return Material(
      color: Palette.side,
      child: SafeArea(
        // One scroll for the whole menu: on a short screen (a phone on its side) the pages and the shift and
        // account controls below them all stay reachable; when there is room the controls sit at the bottom.
        child: CustomScrollView(slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 0),
            sliver: SliverList.list(children: [
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('Phoebix', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 2, 8, 14),
                child: Text([state.store['name'], state.store['branch']].where((s) => '${s ?? ''}'.isNotEmpty).join(' · '),
                    style: TextStyles.small),
              ),
              for (final p in pages)
                if (state.shows(p))
                  item(p.icon, p.title(context), () => state.open(p.key), selected: state.page == p.key,
                      hint: p.key == 'transfers' ? _waiting(context, state.transfers) : p.hint),
              const SizedBox(height: 8),
              item(Icons.search, context.l.search, () => showGlobalSearch(context), hint: 'Ctrl+Space'),
            ]),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                  shift == null
                      ? words.noShiftOpen
                      : words.shiftOpenSince(shift['openedAt'].toString().substring(11, 16), inr(shift['openingCash']! as int)),
                  style: TextStyles.small),
            ),
            OutlinedButton(
              onPressed: () => shift == null ? startShift(context) : endShift(context),
              child: Text(shift == null ? words.startShift : words.endShift),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('${user['name'] ?? ''}\n@${user['username'] ?? ''} · ${roleLabels(context)[user['role']] ?? user['role'] ?? ''}',
                  style: TextStyles.small),
            ),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: state.signOut, child: Text(words.signOut)),
            TextButton(
              onPressed: () => state.setLanguage(state.language == 'te' ? 'en' : 'te'),
              child: Text(words.switchLanguage),
            ),
            // Only an administrator unpairs the device: staff could otherwise cut a counter phone off the PC.
            if (state.onDisconnect != null && state.isAdmin)
              TextButton(
                onPressed: () async {
                  if (await confirm(context, context.l.disconnectFromPc,
                      context.l.stopUsingThisDeviceWithThe,
                      action: context.l.disconnect)) {
                    await state.signOut();
                    state.onDisconnect!(null);
                  }
                },
                child: Text(words.disconnectFromPc),
              ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
