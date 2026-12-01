/// What the whole window shares: the API, who is signed in, the store, the open shift and the visible page.
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../domain/json.dart';

/// A request for the page being opened, such as showing one of its tabs: 'reports' + 'sales'.
class PageRequest {
  const PageRequest(this.page, this.action, [this.value]);

  final String page;
  final String action;
  final Object? value;
}

typedef ShortcutHandler = bool Function(String action);

/// Forgets the paired PC; [reason] is shown on the pairing screen (null when the user chose to disconnect).
typedef Disconnect = void Function(String? reason);

class AppState extends ChangeNotifier {
  AppState(this.api, {this.onDisconnect});

  final PhoebixApi api;

  /// On a phone: forget the paired PC and go back to the pairing screen, saying why. Null on the PC.
  final Disconnect? onDisconnect;

  /// A phone or tablet working on the PC's data.
  bool get isRemote => api.isRemote;

  Json? user;
  Json store = const {};
  Json? shift;
  String page = 'dashboard';

  /// Set by [open] for the page to act on once (then it calls [takeRequest]).
  PageRequest? request;

  /// Bumped whenever data changed in a way other pages show (a sale, a purchase), so they reload.
  int dataVersion = 0;

  final _shortcuts = <String, ShortcutHandler>{};

  bool get signedIn => user != null;

  bool get isAdmin => user?['role'] == 'admin';

  bool get mustChangePassword => user?.flag('mustChangePassword') ?? false;

  Future<void> login(String username, String password) async {
    final signedIn = await api.record('auth.login', {'username': username, 'password': password});
    user = signedIn;
    page = 'dashboard';
    if (!mustChangePassword) await loadShell();
    notifyListeners();
  }

  Future<void> changePassword(String current, String next) async {
    user = await api.record('auth.changePassword', {'current': current, 'next': next});
    await loadShell();
    notifyListeners();
  }

  /// Store name and the user's open shift, for the sidebar.
  Future<void> loadShell() async {
    store = await api.record('settings.store');
    shift = await api.maybeRecord('shifts.current');
  }

  /// A user record was saved; when it is the signed-in user, show the new details (the menu's name).
  void userChanged(Json saved) {
    if (user == null || saved['id'] != user!['id']) return;
    user = saved;
    notifyListeners();
  }

  Future<void> reloadShift() async {
    shift = await api.maybeRecord('shifts.current');
    notifyListeners();
  }

  Future<void> reloadStore() async {
    store = await api.record('settings.store');
    notifyListeners();
  }

  /// The PC no longer knows this phone (it was removed in Settings there): say so, then go back to pairing.
  /// True when handled.
  bool unpaired(ApiError error) {
    if (error.kind != 'notPaired' || onDisconnect == null) return false;
    user = null;
    onDisconnect!(error.message);
    return true;
  }

  Future<void> signOut() async {
    try {
      await api.call('auth.logout');
    } on ApiError {
      // Already signed out on the other side (for example after the PC signed an idle phone out).
    }
    user = null;
    shift = null;
    request = null;
    _shortcuts.clear();
    notifyListeners();
  }

  /// Show [key]; returns false (and changes nothing) when the page is not open to this user.
  bool open(String key, {String? action, Object? value}) {
    if (!pages.any((p) => p.key == key && (!p.adminOnly || isAdmin))) return false;
    page = key;
    request = action == null ? null : PageRequest(key, action, value);
    notifyListeners();
    return true;
  }

  /// The pending request for [key], once.
  PageRequest? takeRequest(String key) {
    final found = request;
    if (found == null || found.page != key) return null;
    request = null;
    return found;
  }

  void dataChanged() {
    dataVersion++;
    notifyListeners();
  }

  /// A page's own shortcuts (save, print, bill tabs…); they act only while that page is the visible one.
  void setShortcuts(String pageKey, ShortcutHandler? handler) {
    if (handler == null) {
      _shortcuts.remove(pageKey);
    } else {
      _shortcuts[pageKey] = handler;
    }
  }

  bool pageShortcut(String action) => _shortcuts[page]?.call(action) ?? false;
}

/// One entry of the menu.
class PageInfo {
  const PageInfo(this.key, this.label, this.icon, {this.adminOnly = false, this.hint});

  final String key;
  final String label;
  final IconData icon;
  final bool adminOnly;

  /// Keyboard shortcut shown next to the label on the desktop.
  final String? hint;
}

const pages = [
  PageInfo('dashboard', 'Dashboard', Icons.dashboard_outlined),
  PageInfo('pos', 'New Sale', Icons.receipt_long_outlined, hint: 'F1'),
  PageInfo('purchases', 'Purchases', Icons.inventory_2_outlined, hint: 'F2'),
  PageInfo('inventory', 'Inventory', Icons.medication_outlined),
  PageInfo('customers', 'Customers', Icons.people_outline),
  PageInfo('rewards', 'Rewards & Offers', Icons.card_giftcard_outlined, adminOnly: true),
  PageInfo('reports', 'Reports', Icons.bar_chart_outlined),
  PageInfo('users', 'Users', Icons.key_outlined, adminOnly: true),
  PageInfo('settings', 'Settings', Icons.settings_outlined, adminOnly: true),
];

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({required AppState state, required super.child, super.key}) : super(notifier: state);

  /// The app state; [listen] rebuilds the caller when it changes.
  static AppState of(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<AppScope>()
        : context.getInheritedWidgetOfExactType<AppScope>();
    return scope!.notifier!;
  }
}
