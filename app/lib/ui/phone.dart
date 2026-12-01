/// A phone or tablet: paired with the shop's PC, it runs the same screens on the PC's data.
///
/// The first time (and after the PC removes it) the phone shows the pairing screen: scan the QR code from
/// Settings → Phones & tablets on the PC, or paste its text. The pairing is kept in the app's storage.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../api/api.dart';
import '../api/protocol.dart';
import '../api/remote.dart';
import '../platform/link_store.dart';
import 'app.dart';
import 'theme.dart';

/// Loads and saves the pairing; [pair] is injectable for tests.
class PhoneRoot extends StatefulWidget {
  const PhoneRoot({this.load = loadLink, this.save = saveLink, this.forget = forgetLink, this.connect, super.key});

  final Future<HubLink?> Function() load;
  final Future<void> Function(HubLink link) save;
  final Future<void> Function() forget;

  /// Builds the API for a link (tests point discovery at the loopback address).
  final RemoteApi Function(HubLink link, void Function(HubLink) onMoved)? connect;

  @override
  State<PhoneRoot> createState() => _PhoneRootState();
}

class _PhoneRootState extends State<PhoneRoot> {
  HubLink? _link;
  RemoteApi? _api;
  String? _reason;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    final link = await widget.load();
    if (mounted) {
      setState(() {
        _loading = false;
        if (link != null) _use(link);
      });
    }
  }

  void _use(HubLink link) {
    _link = link;
    _api = widget.connect?.call(link, widget.save) ?? RemoteApi(link, onLinkChanged: widget.save);
  }

  Future<void> _paired(HubLink link) async {
    await widget.save(link);
    if (mounted) {
      setState(() {
        _reason = null;
        _use(link);
      });
    }
  }

  Future<void> _disconnect(String? reason) async {
    await widget.forget();
    await _api?.close();
    if (mounted) {
      setState(() {
        _link = null;
        _api = null;
        _reason = reason;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = _api;
    if (_loading) return const MaterialApp(home: Scaffold(body: Center(child: CircularProgressIndicator())));
    if (api == null) {
      return MaterialApp(
        title: 'Phoebix',
        debugShowCheckedModeBanner: false,
        theme: phoebixTheme(),
        home: PairPage(onPaired: _paired, reason: _reason),
      );
    }
    return PhoebixApp(key: ValueKey(_link!.token), api: api, onDisconnect: _disconnect);
  }
}

/// Connect this device to the shop's PC.
class PairPage extends StatefulWidget {
  const PairPage({required this.onPaired, this.reason, super.key});

  final Future<void> Function(HubLink link) onPaired;

  /// Why the phone is here again (the PC removed it), if it was paired before.
  final String? reason;

  @override
  State<PairPage> createState() => _PairPageState();
}

class _PairPageState extends State<PairPage> {
  final _text = TextEditingController();
  late final _name = TextEditingController(text: _defaultName());
  String? _error;
  var _busy = false;

  static bool get canScan => Platform.isAndroid || Platform.isIOS;

  static String _defaultName() {
    try {
      final host = Platform.localHostname;
      if (host.isNotEmpty && host != 'localhost') return host;
    } on Object {
      // fall through
    }
    return Platform.isAndroid ? 'Android phone' : 'Phoebix device';
  }

  @override
  void dispose() {
    _text.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final scanned = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const _ScanPage()));
    if (scanned == null || !mounted) return;
    _text.text = scanned;
    await _connect();
  }

  Future<void> _connect() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final link = await RemoteApi.pair(_text.text, _name.text.trim());
      await widget.onPaired(link);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('Phoebix', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Palette.green)),
                  const SizedBox(height: 4),
                  const Text('Connect to your shop PC', style: TextStyles.h2),
                  const SizedBox(height: 12),
                  if (widget.reason != null)
                    Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(widget.reason!, style: TextStyles.error)),
                  const Text('1. Connect this device to the shop Wi-Fi.\n'
                      '2. On the PC, open Settings → Phones & tablets and tap “Pair a phone or tablet”.\n'
                      '3. Scan the code it shows.', style: TextStyles.muted),
                  const SizedBox(height: 18),
                  TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name for this device',
                      helperText: 'Shown on the PC, e.g. “Counter phone”')),
                  const SizedBox(height: 16),
                  if (canScan) ...[
                    FilledButton.icon(onPressed: _busy ? null : _scan, icon: const Icon(Icons.qr_code_scanner),
                        label: const Text("Scan the PC's code")),
                    const SizedBox(height: 16),
                    const Text('No camera? Paste the text shown under the code:', style: TextStyles.small),
                    const SizedBox(height: 6),
                  ],
                  TextField(
                    key: const Key('pair-text'),
                    controller: _text,
                    minLines: 1,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Pairing text (phoebix://pair?…)'),
                    onSubmitted: (_) => _connect(),
                  ),
                  if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: TextStyles.error)),
                  const SizedBox(height: 12),
                  (canScan ? OutlinedButton.new : FilledButton.new)(
                    key: const Key('pair-connect'),
                    onPressed: _busy ? null : _connect,
                    child: _busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Connect'),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// The camera, until it sees a Phoebix pairing code.
class _ScanPage extends StatefulWidget {
  const _ScanPage();

  @override
  State<_ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<_ScanPage> {
  var _done = false;

  void _found(BarcodeCapture capture) {
    if (_done) return;
    final value = capture.barcodes.map((b) => b.rawValue ?? '').where((v) => v.startsWith(pairScheme)).firstOrNull;
    if (value == null) return;
    _done = true;
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text("Scan the PC's code")),
        body: MobileScanner(onDetect: _found),
      );
}
