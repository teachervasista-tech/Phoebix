/// Sign-in, and the password change a new account must make before it can work.
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'widgets.dart';
import 'words.dart';

class _CenteredCard extends StatelessWidget {
  const _CenteredCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: AutofillGroup(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min,
                        children: children),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

const _brand = Text('Phoebix', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Palette.green));

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(context, listen: false).login(_username.text, _password.text);
    } on ApiError catch (error) {
      if (!mounted) return;
      if (AppScope.of(context, listen: false).unpaired(error)) return;
      setState(() => _error = shownError(context, error.message));
      _password.clear();
      _passwordFocus.requestFocus();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _CenteredCard(children: [
        _brand,
        Text(context.l.pharmacyBillingInventoryRewards, style: TextStyles.muted),
        const SizedBox(height: 24),
        TextField(
          key: const Key('login-username'),
          controller: _username,
          autofocus: true,
          autofillHints: const [AutofillHints.username],
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: context.l.loginId),
          onSubmitted: (_) => _passwordFocus.requestFocus(),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('login-password'),
          controller: _password,
          focusNode: _passwordFocus,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          decoration: InputDecoration(labelText: context.l.password),
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorNote(_error!)),
        const SizedBox(height: 18),
        FilledButton(
          key: const Key('login-submit'),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(context.l.signIn),
        ),
      ]);
}

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_next.text != _confirm.text) {
      setState(() => _error = context.l.theNewPasswordsDoNotMatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(context, listen: false).changePassword(_current.text, _next.text);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = shownError(context, error.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context, listen: false);
    return _CenteredCard(children: [
      _brand,
      const SizedBox(height: 8),
      Text(context.l.chooseANewPassword, style: TextStyles.h2),
      const SizedBox(height: 4),
      Text(context.l.thisAccountUsesATemporaryPassword,
          style: TextStyles.muted),
      const SizedBox(height: 18),
      TextField(controller: _current, obscureText: true, autofocus: true,
          decoration: InputDecoration(labelText: context.l.currentPassword)),
      const SizedBox(height: 12),
      TextField(controller: _next, obscureText: true, autofillHints: const [AutofillHints.newPassword],
          decoration: InputDecoration(labelText: context.l.newPassword)),
      const SizedBox(height: 12),
      TextField(controller: _confirm, obscureText: true, decoration: InputDecoration(labelText: context.l.confirmNewPassword),
          onSubmitted: (_) => _submit()),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrorNote(_error!)),
      const SizedBox(height: 18),
      FilledButton(onPressed: _busy ? null : _submit, child: Text(context.l.changePassword)),
      const SizedBox(height: 8),
      TextButton(onPressed: state.signOut, child: Text(context.l.signOut)),
    ]);
  }
}
