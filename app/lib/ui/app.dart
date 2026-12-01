/// The app root: theme, app state, and which screen to show (sign-in, password change or the shell).
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'login.dart';
import 'shell.dart';
import 'state.dart';
import 'theme.dart';

class PhoebixApp extends StatefulWidget {
  const PhoebixApp({required this.api, this.onDisconnect, super.key});

  final PhoebixApi api;

  /// On a phone: unpair and go back to the pairing screen.
  final Disconnect? onDisconnect;

  @override
  State<PhoebixApp> createState() => _PhoebixAppState();
}

class _PhoebixAppState extends State<PhoebixApp> {
  late final AppState _state = AppState(widget.api, onDisconnect: widget.onDisconnect);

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
          theme: phoebixTheme(),
          home: const _Gate(),
        ),
      );
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.signedIn) return const LoginPage();
    if (state.mustChangePassword) return const ChangePasswordPage();
    return const Shell();
  }
}
