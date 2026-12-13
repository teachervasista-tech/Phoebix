/// Who is signed in, to which head office, and the branches they may see: one ChangeNotifier, given to the widget
/// tree by [OwnerScope] (the branch app's pattern; no state library).
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'push.dart';

/// Where the sign-in is kept between launches: the server address, the session token and who it is.
abstract final class Keys {
  static const server = 'server';
  static const token = 'token';
  static const user = 'user';
  static const language = 'language';
}

/// The head office this page was served from, when the web build runs at /owner/ on the server.
String webServer() => kIsWeb && Uri.base.path.startsWith('/owner') ? Uri.base.origin : '';

class OwnerState extends ChangeNotifier {
  OwnerState(this.api, this.prefs, {String Function() defaultServer = webServer, BrowserPush? push})
      : push = push ?? BrowserPush() {
    api.server = prefs.getString(Keys.server) ?? defaultServer();
    api.token = prefs.getString(Keys.token);
    final saved = prefs.getString(Keys.user);
    user = api.token == null || saved == null ? null : (jsonDecode(saved) as Map).cast<String, Object?>();
  }

  final OwnerApi api;
  final SharedPreferences prefs;

  /// This browser's notifications (web only).
  final BrowserPush push;

  /// How many alerts the person has not seen yet (the badge on Alerts).
  int unread = 0;

  /// Who is signed in: {username, name, role, mustChange, org: {id, name}}; null when signed out.
  Json? user;

  /// Set when a sign-in ended without the person signing out (expired, password changed elsewhere).
  String notice = '';

  String get server => api.server;

  bool get signedIn => user != null && api.token != null;

  bool get mustChange => user?.flag('mustChange') ?? false;

  String get orgName => user?.obj('org').str('name') ?? '';

  /// The screens' language on this device: 'en' or 'te'.
  String get language => prefs.getString(Keys.language) == 'te' ? 'te' : 'en';

  Future<void> setLanguage(String next) async {
    await prefs.setString(Keys.language, next);
    notifyListeners();
  }

  /// An owner, not a manager: only owners change the central product list.
  bool get isOwner => user?.str('role') == 'owner';

  /// Signs in to [server] (checked: https, or http on this computer).
  Future<void> signIn(String server, String username, String password) async {
    final String address;
    try {
      address = headOfficeAddress(server);
    } on ProtocolError catch (error) {
      throw ApiError(error.message);
    }
    if (username.trim().isEmpty || password.isEmpty) throw const ApiError('Enter your username and password.');
    api
      ..server = address
      ..token = null;
    final reply = await api.login(username.trim(), password);
    await prefs.setString(Keys.server, address);
    await _keep(reply.str('token'), reply.obj('user'));
  }

  /// Changes the password (the temporary one at first sign-in).
  Future<void> changePassword(String current, String next, String repeat) async {
    if (next != repeat) throw const ApiError('The two new passwords are not the same.');
    final reply = await api.changePassword(current, next);
    await _keep(api.token!, reply.obj('user'));
  }

  /// Asks the head office how many alerts are unseen. Quiet when it cannot be reached; signs out when the
  /// sign-in has ended.
  Future<void> refreshAlerts() async {
    if (!signedIn || mustChange) return;
    try {
      seeAlerts((await api.alerts()).integer('unread'));
    } on ApiError catch (error) {
      if (error.needsSignIn) await sessionEnded();
    }
  }

  /// [count] alerts are unseen now.
  void seeAlerts(int count) {
    if (count == unread) return;
    unread = count;
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      // A browser shared by others stops getting this person's alerts.
      final endpoint = push.supported ? await push.unsubscribe() : null;
      if (endpoint != null && api.token != null) await api.unsubscribePush(endpoint);
    } on Object {
      // Its subscription ends at the head office when the push service says it is gone.
    }
    try {
      if (api.token != null) await api.logout();
    } on ApiError {
      // Signed out here whatever the server says; its session ends by itself.
    }
    await _forget('');
  }

  /// The server no longer knows the sign-in: back to the sign-in page, saying why.
  Future<void> sessionEnded() => _forget('Your sign-in has ended. Sign in again.');

  Future<void> _keep(String token, Json who) async {
    api.token = token;
    user = who;
    notice = '';
    await prefs.setString(Keys.token, token);
    await prefs.setString(Keys.user, jsonEncode(who));
    notifyListeners();
  }

  Future<void> _forget(String why) async {
    api.token = null;
    user = null;
    unread = 0;
    notice = why;
    await prefs.remove(Keys.token);
    await prefs.remove(Keys.user);
    notifyListeners();
  }
}

class OwnerScope extends InheritedNotifier<OwnerState> {
  const OwnerScope({required OwnerState state, required super.child, super.key}) : super(notifier: state);

  static OwnerState of(BuildContext context, {bool listen = true}) => listen
      ? context.dependOnInheritedWidgetOfExactType<OwnerScope>()!.notifier!
      : context.getInheritedWidgetOfExactType<OwnerScope>()!.notifier!;
}
