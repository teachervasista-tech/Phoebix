/// Activating this PC with its Phoebix licence key. Shown instead of the
/// sign-in screen while the PC has no valid licence; phones are covered by the PC's licence and never see it.
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'registration.dart';
import 'state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'widgets.dart';

class ActivationPage extends StatefulWidget {
  const ActivationPage({super.key});

  @override
  State<ActivationPage> createState() => _ActivationPageState();
}

class _ActivationPageState extends State<ActivationPage> {
  final _key = TextEditingController();
  String? _error;
  var _busy = false;
  var _sending = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final app = AppScope.of(context, listen: false);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final status = await app.api.record('license.activate', {'key': _key.text});
      if (!mounted) return;
      if (!status.flag('ok')) setState(() => _error = status.str('message'));
      app.licenceChanged(status);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendRegistration() async {
    final app = AppScope.of(context, listen: false);
    setState(() => _sending = true);
    await app.sendRegistration();
    if (!mounted) return;
    setState(() => _sending = false);
    final message = app.registration?.str('message') ?? '';
    if (app.registrationPending && message.isNotEmpty) toast(context, message);
  }

  /// What became of the shop's registration email, when this PC registered.
  Widget? _registrationNote(AppState app) {
    final registration = app.registration;
    if (registration == null || !registration.flag('registered')) return null;
    if (registration.flag('sent')) {
      return Text('Your registration was sent to ${registration.str('to')}. Your licence key will be emailed to you.',
          key: const Key('registration-sent'), style: TextStyles.small);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const ErrorNote('Your registration email has not been sent yet. Phoebix will try again when it next starts.'),
      Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
        TextButton(onPressed: () => copyRegistration(context, registration), child: const Text('Copy details')),
        TextButton(
          key: const Key('registration-send-again'),
          onPressed: _sending ? null : _sendRegistration,
          child: Text(_sending ? 'Sending…' : 'Send again'),
        ),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final licence = app.licence ?? const <String, Object?>{};
    final registered = _registrationNote(app);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                  const Text('Phoebix', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Palette.green)),
                  const SizedBox(height: 4),
                  const Text('Activate this computer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(licence.str('message', 'Enter your licence key to activate Phoebix on this computer.'),
                      key: const Key('licence-message')),
                  if (registered != null) ...[const SizedBox(height: 12), registered],
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('licence-key'),
                    controller: _key,
                    autofocus: true,
                    enabled: !_busy,
                    decoration: const InputDecoration(labelText: 'Licence key'),
                    onSubmitted: (_) => _activate(),
                  ),
                  const SizedBox(height: 6),
                  Text('Computer ID: ${licence.str('fingerprint', '—')} · an internet connection is needed to activate.',
                      style: TextStyles.small),
                  if (_error != null)
                    Padding(padding: const EdgeInsets.only(top: 10), child: ErrorNote(_error!)),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      key: const Key('licence-activate'),
                      onPressed: _busy ? null : _activate,
                      child: Text(_busy ? 'Activating…' : 'Activate'),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
