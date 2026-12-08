/// The app root: theme, app state, and which screen to show (licence activation, sign-in, password change or
/// the shell). On the PC, closing the window takes the closing backup first.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'package:phoebix_core/json.dart';
import '../platform/window.dart';
import 'activation.dart';
import 'login.dart';
import 'registration.dart';
import 'shell.dart';
import 'state.dart';
import 'package:phoebix_ui_kit/theme.dart';

class PhoebixApp extends StatefulWidget {
  const PhoebixApp(
      {required this.api, this.onDisconnect, this.licence, this.registration, this.compact = false, super.key});

  final PhoebixApi api;

  /// The phone look: shorter fields, buttons and rows (see [phoebixTheme]).
  final bool compact;

  /// On a phone: unpair and go back to the pairing screen.
  final Disconnect? onDisconnect;

  /// The licence status checked before the window opened (main.dart), so the first screen is the right one.
  final Json? licence;

  /// Whether this PC still has to register the shop (main.dart), checked with the licence.
  final Json? registration;

  @override
  State<PhoebixApp> createState() => _PhoebixAppState();
}

class _PhoebixAppState extends State<PhoebixApp> {
  late final AppState _state =
      AppState(widget.api, onDisconnect: widget.onDisconnect, licence: widget.licence, registration: widget.registration);

  @override
  void initState() {
    super.initState();
    unawaited(_state.startLicenceChecks());
    unawaited(_state.sendRegistration());
    if (!widget.api.isRemote) unawaited(runBeforeWindowCloses(_closing));
  }

  /// The window is closing: take the closing backup (when automatic backups are on), then let it close.
  Future<void> _closing() async {
    if (_state.closing) return;
    _state.beginClosing();
    try {
      await widget.api.call('backup.auto', {'reason': 'close', 'force': true}).timeout(const Duration(minutes: 2));
    } on Object {
      // The backup status in Settings records a failure; closing must never hang on it.
    }
    await widget.api.close();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
        state: _state,
        child: MaterialApp(
          title: 'Phoebix',
          debugShowCheckedModeBanner: false,
          theme: phoebixTheme(compact: widget.compact),
          home: const _Gate(),
        ),
      );
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (state.closing) return const _Closing();
    if (state.mustRegister) return const RegistrationPage();
    if (!state.licensed) return const ActivationPage();
    if (!state.signedIn) return const LoginPage();
    if (state.mustChangePassword) return const ChangePasswordPage();
    return const Shell();
  }
}

class _Closing extends StatelessWidget {
  const _Closing();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Saving a backup before closing…'),
          ]),
        ),
      );
}
