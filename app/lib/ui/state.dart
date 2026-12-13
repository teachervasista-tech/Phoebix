/// What the whole window shares: the API, who is signed in, the store, the open shift and the visible page.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'package:phoebix_core/json.dart';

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

/// While Phoebix is open on a licensed PC it checks the licence online this often.
const licenceRecheck = Duration(hours: 6);

class AppState extends ChangeNotifier {
  AppState(this.api, {this.onDisconnect, this.licence, this.registration, this.language = 'en', this.saveLanguage});

  final PhoebixApi api;

  /// On a phone: forget the paired PC and go back to the pairing screen, saying why. Null on the PC.
  final Disconnect? onDisconnect;

  /// A phone or tablet working on the PC's data.
  bool get isRemote => api.isRemote;

  Json? user;
  Json store = const {};

  /// For the menu: {connected, toDispatch, toReceive} (transfer.summary). Transfers shows only when connected.
  Json transfers = const {};
  Json? shift;
  String page = 'dashboard';

  /// Set by [open] for the page to act on once (then it calls [takeRequest]).
  PageRequest? request;

  /// Bumped whenever data changed in a way other pages show (a sale, a purchase), so they reload.
  int dataVersion = 0;

  final _shortcuts = <String, ShortcutHandler>{};

  /// This PC's licence status as last checked (null: not checked yet, treated as fine until the check says
  /// otherwise; the PC refuses every call without a licence anyway). Phones are covered by the PC's licence.
  Json? licence;

  /// This PC's shop registration (first run): {show, registered, sent, message, …}; null when not checked.
  Json? registration;

  /// The shop has to register before the activation screen (a new PC that was never activated).
  bool get mustRegister => !isRemote && (registration?.flag('show') ?? false);

  /// A registration is saved but its email has not gone yet.
  bool get registrationPending =>
      (registration?.flag('registered') ?? false) && !(registration?.flag('sent') ?? false);

  void registrationChanged(Json status) {
    registration = status;
    notifyListeners();
  }

  /// Sends a registration email that could not be sent before (no internet then). Quiet when it fails again.
  Future<void> sendRegistration() async {
    if (isRemote || !registrationPending) return;
    try {
      registrationChanged(await api.record('registration.send'));
    } on ApiError {
      // Tried again on the next start, or from the activation screen.
    }
  }

  /// The screens' language on this device: 'en' or 'te'.
  String language;

  /// Keeps this device's language for the next start (null in tests).
  final Future<void> Function(String language)? saveLanguage;

  Future<void> setLanguage(String next) async {
    if (next == language) return;
    language = next;
    notifyListeners();
    await saveLanguage?.call(next);
  }

  /// The window is closing (taking the closing backup).
  bool closing = false;
  Timer? _recheck;

  bool get licensed => isRemote || (licence?.flag('ok') ?? true);

  bool get signedIn => user != null;

  /// Checks the licence offline at once, then online in the background and every few hours after.
  Future<void> startLicenceChecks() async {
    if (isRemote) return;
    await checkLicence();
    if (!(licence?.flag('required') ?? false)) return;
    unawaited(checkLicence(online: true));
    _recheck = Timer.periodic(licenceRecheck, (_) => checkLicence(online: true));
  }

  /// [online] renews the licence file with Keygen first (when it can be reached).
  Future<void> checkLicence({bool online = false}) async {
    if (isRemote) return;
    try {
      licenceChanged(await api.record(online ? 'license.check' : 'license.status'));
    } on ApiError catch (error) {
      licenceChanged({'ok': false, 'required': true, 'message': error.message});
    }
  }

  /// A new licence status (activated, checked, deactivated); without a valid one everyone is signed out.
  void licenceChanged(Json status) {
    licence = status;
    if (!licensed) {
      user = null;
      shift = null;
      request = null;
    }
    notifyListeners();
  }

  /// The PC refused a call because the licence stopped being valid: show the activation screen.
  void licenceLost(String message) => licenceChanged({...?licence, 'ok': false, 'message': message});

  void beginClosing() {
    closing = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _recheck?.cancel();
    super.dispose();
  }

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
    transfers = await api.record('transfer.summary');
  }

  /// Whether [page] is in this user's menu.
  bool shows(PageInfo page) => (!page.adminOnly || isAdmin) && (!page.headOffice || transfers.flag('connected'));

  /// The menu's transfers: after connecting to a head office, and after dispatching or receiving.
  Future<void> reloadTransfers() async {
    transfers = await api.record('transfer.summary');
    notifyListeners();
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
    if (!pages.any((p) => p.key == key && shows(p))) return false;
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
  const PageInfo(this.key, this.label, this.icon, {this.adminOnly = false, this.headOffice = false, this.hint});

  final String key;
  final String label;
  final IconData icon;
  final bool adminOnly;

  /// Only on a PC connected to a head office (a branch of a pharmacy group).
  final bool headOffice;

  /// Keyboard shortcut shown next to the label on the desktop.
  final String? hint;
}

const pages = [
  PageInfo('dashboard', 'Dashboard', Icons.dashboard_outlined),
  PageInfo('pos', 'New Sale', Icons.receipt_long_outlined, hint: 'F1'),
  PageInfo('purchases', 'Purchases', Icons.inventory_2_outlined, hint: 'F2'),
  PageInfo('inventory', 'Inventory', Icons.medication_outlined),
  PageInfo('transfers', 'Transfers', Icons.local_shipping_outlined, headOffice: true),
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
