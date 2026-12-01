/// Activating this PC with its Phoebix licence key (ported from phx/ui/activation.py). Shown instead of the
/// sign-in screen while the PC has no valid licence; phones are covered by the PC's licence and never see it.
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../domain/json.dart';
import 'state.dart';
import 'theme.dart';

class ActivationPage extends StatefulWidget {
  const ActivationPage({super.key});

  @override
  State<ActivationPage> createState() => _ActivationPageState();
}

class _ActivationPageState extends State<ActivationPage> {
  final _key = TextEditingController();
  String? _error;
  var _busy = false;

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

  @override
  Widget build(BuildContext context) {
    final licence = AppScope.of(context).licence ?? const <String, Object?>{};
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
                    Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: TextStyles.error)),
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
