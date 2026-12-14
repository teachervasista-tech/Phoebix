/// A phone or tablet: paired with the shop's PC, it runs the same screens on the PC's data.
///
/// The first time (and after the PC removes it) the phone shows the pairing screen: scan the QR code from
/// Settings → Phones & tablets on the PC, or paste its text. The pairing is kept in the app's storage.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:phoebix_ui_kit/words.dart';

import '../api/api.dart';
import '../api/protocol.dart';
import '../api/remote.dart';
import '../platform/link_store.dart';
import '../platform/prefs.dart';
import 'app.dart';
import 'scan.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'widgets.dart';
import 'words.dart';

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
  var _language = 'en';

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    final link = await widget.load();
    final language = await loadLanguage();
    if (mounted) {
      setState(() {
        _loading = false;
        _language = language;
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
        theme: phoebixTheme(compact: true),
        locale: Locale(_language),
        supportedLocales: L.supportedLocales,
        localizationsDelegates: const [L.delegate, KitL.delegate, ...GlobalMaterialLocalizations.delegates],
        home: PairPage(onPaired: _paired, reason: _reason),
      );
    }
    return PhoebixApp(key: ValueKey(_link!.token), api: api, onDisconnect: _disconnect, compact: true,
        language: _language, saveLanguage: (language) {
          _language = language;
          return saveLanguage(language);
        });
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
    final scanned = await scanWithCamera(context, title: context.l.scanThePcSCode, accept: (v) => v.startsWith(pairScheme));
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
      if (mounted) setState(() => _error = shownError(context, error.message));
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
                  Text(context.l.connectToYourShopPc, style: TextStyles.h2),
                  const SizedBox(height: 12),
                  if (widget.reason != null)
                    Padding(padding: const EdgeInsets.only(bottom: 12),
                        child: ErrorNote(shownError(context, widget.reason!))),
                  Text(context.l.n1ConnectThisDeviceToThe, style: TextStyles.muted),
                  const SizedBox(height: 18),
                  TextField(controller: _name, decoration: InputDecoration(labelText: context.l.nameForThisDevice,
                      helperText: context.l.shownOnThePcEG)),
                  const SizedBox(height: 16),
                  if (canScan) ...[
                    FilledButton.icon(onPressed: _busy ? null : _scan, icon: const Icon(Icons.qr_code_scanner),
                        label: Text(context.l.scanThePcSCode)),
                    const SizedBox(height: 16),
                    Text(context.l.noCameraPasteTheTextShown, style: TextStyles.small),
                    const SizedBox(height: 6),
                  ],
                  TextField(
                    key: const Key('pair-text'),
                    controller: _text,
                    minLines: 1,
                    maxLines: 3,
                    // A long link wraps, but it is one line: Enter connects instead of starting a new line.
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.go,
                    decoration: InputDecoration(labelText: context.l.pairingTextPhoebixPair),
                    onSubmitted: (_) => _connect(),
                  ),
                  if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrorNote(_error!)),
                  const SizedBox(height: 12),
                  (canScan ? OutlinedButton.new : FilledButton.new)(
                    key: const Key('pair-connect'),
                    onPressed: _busy ? null : _connect,
                    child: _busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(context.l.connect),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// The camera, until it sees a Phoebix pairing code.
