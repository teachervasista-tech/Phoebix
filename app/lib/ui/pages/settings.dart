/// Settings (administrators): the store profile printed on invoices, the bank account shown as "Pay to", and on
/// the PC itself backups, the licence, PhonePe and phones & tablets.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../api/api.dart';
import 'package:phoebix_core/compliance.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/rules.dart' as rules;
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';
import 'settings_pc.dart';
import '../words.dart';

const storeFields = [
  ('name', 'Store name'), ('branch', 'Branch'), ('address', 'Address'), ('city', 'City'), ('state', 'State'),
  ('pincode', 'PIN code'), ('phone', 'Phone'), ('gstin', 'GSTIN'), ('invoicePrefix', 'Invoice prefix'),
];

/// The registered pharmacist, saved with the store profile.
const pharmacistFields = [('pharmacistName', 'Registered pharmacist'), ('pharmacistRegNo', 'Pharmacy Council reg. no.')];
const bankFields = [
  ('accountHolder', 'Account holder'), ('bankName', 'Bank name'), ('branch', 'Branch'), ('accountNumber', 'Account number'),
  ('ifsc', 'IFSC'), ('upiId', 'UPI ID'),
];

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late AppState _app;
  final _store = {for (final (k, _) in [...storeFields, ...pharmacistFields]) k: TextEditingController()};

  /// Each licence form's number and valid-up-to date; a form left without a number is not held.
  final _licences = {for (final form in licenceForms.keys) form: (TextEditingController(), TextEditingController())};
  var _strictScheduleH = false;
  String? _licenceError;
  final _bank = {for (final (k, _) in bankFields) k: TextEditingController()};
  var _accountType = rules.accountTypes.first;
  final _accountTypeFocus = FocusNode(); // kept: the dropdown is rebuilt (new key) on each choice
  final _port = TextEditingController();
  var _hubEnabled = false;
  Object? _shown;
  String? _storeError;
  String? _bankError;
  String? _hubError;
  int? _selectedDevice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context, listen: false);
  }

  @override
  void dispose() {
    _accountTypeFocus.dispose();
    for (final c in [..._store.values, ..._bank.values, for (final (n, u) in _licences.values) ...[n, u], _port]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Fills the forms from what is saved, once per load, so a reload does not undo typing in progress.
  void _show((Json, Json, Json, List<Json>, Json) data) {
    if (identical(data, _shown)) return;
    _shown = data;
    final (store, bank, hub, _, _) = data;
    for (final e in _store.entries) {
      e.value.text = store.str(e.key);
    }
    for (final e in _bank.entries) {
      e.value.text = bank.str(e.key);
    }
    final held = {for (final l in store.objects('licences')) l.str('form'): l};
    for (final MapEntry(key: form, value: (number, upto)) in _licences.entries) {
      number.text = held[form]?.str('number') ?? '';
      upto.text = held[form]?.str('validUpto') ?? '';
    }
    _strictScheduleH = store.flag('strictScheduleH');
    _accountType = rules.accountTypes.contains(bank.str('accountType')) ? bank.str('accountType') : rules.accountTypes.first;
    _hubEnabled = hub.flag('enabled');
    _port.text = '${hub.integer('port', 8765)}';
  }

  /// The store profile and the licences are saved together (one record); each panel shows its own error.
  Future<void> _saveStore({bool licences = false}) async {
    try {
      await _app.api.call('settings.saveStore', {'data': {
        for (final e in _store.entries) e.key: e.value.text,
        'licences': [
          for (final MapEntry(key: form, value: (number, upto)) in _licences.entries)
            if (number.text.trim().isNotEmpty) {'form': form, 'number': number.text, 'validUpto': upto.text},
        ],
        'strictScheduleH': _strictScheduleH,
      }});
    } on ApiError catch (error) {
      if (!mounted) return;
      final message = shownError(context, error.message);
      setState(() => licences ? _licenceError = message : _storeError = message);
      return;
    }
    setState(() => _storeError = _licenceError = null);
    await _app.reloadStore();
    if (mounted) toast(context, licences ? context.l.licencesAndPharmacistSaved : context.l.storeProfileSaved);
  }

  Future<void> _saveBank() async {
    try {
      await _app.api.call('settings.saveBank',
          {'data': {for (final e in _bank.entries) e.key: e.value.text, 'accountType': _accountType}});
    } on ApiError catch (error) {
      setState(() => _bankError = shownError(context, error.message));
      return;
    }
    setState(() => _bankError = null);
    if (mounted) toast(context, context.l.bankDetailsSaved);
  }

  Future<void> _saveHub() async {
    try {
      await _app.api.call('devices.saveHubSettings', {'data': {'enabled': _hubEnabled, 'port': _port.text.trim()}});
    } on ApiError catch (error) {
      setState(() => _hubError = shownError(context, error.message));
      return;
    }
    if (!mounted) return;
    final status = await guard(context, () => _app.api.record('hub.apply'));
    if (!mounted) return;
    final problem = status?.str('error') ?? '';
    setState(() => _hubError = problem.isEmpty ? null : problem);
    _app.dataChanged();
    toast(context,
        status?.flag('running') ?? false ? context.l.phonesAndTabletsCanConnectNow : context.l.phonesTabletsSettingSaved);
  }

  Future<void> _pair() async {
    final paired = await showDialog<String>(context: context, barrierDismissible: false, builder: (_) => const _PairingDialog());
    if (!mounted) return;
    _app.dataChanged();
    if (paired != null) toast(context, context.l.isPairedSignInOnIt(paired));
  }

  /// One line on whether phones can connect now.
  String _hubLine(Json status) {
    if (status.flag('running')) {
      return context.l.readyForPhonesAtIfWindows(status.str('address'), status.integer('port'));
    }
    if (status.str('error').isNotEmpty) return status.str('error');
    return context.l.offPhonesAndTabletsCannotConnect;
  }

  Future<void> _removeDevice() async {
    final id = _selectedDevice;
    if (id == null) return;
    if (!await confirm(context, context.l.removeDevice,
        context.l.removeThisDeviceItStopsWorking, action: context.l.remove)) {
      return;
    }
    if (!mounted) return;
    final done = await guard(context, () => _app.api.call('devices.revoke', {'deviceId': id}).then((_) => true));
    if (done == true) {
      _app.dataChanged();
      if (mounted) toast(context, context.l.deviceRemoved);
    }
  }

  @override
  Widget build(BuildContext context) => Loader<(Json, Json, Json, List<Json>, Json)>(
        load: () async => (
          await _app.api.record('settings.store'),
          await _app.api.record('settings.bank'),
          // The device list and the hub belong to the PC; a phone does not see them.
          _app.isRemote ? <String, Object?>{} : await _app.api.record('devices.hubSettings'),
          _app.isRemote ? <Json>[] : await _app.api.records('devices.list'),
          _app.isRemote ? <String, Object?>{} : await _app.api.record('hub.status'),
        ),
        builder: (context, data, reload) {
          _show(data);
          return PageFrame(
            title: context.l.settings,
            subtitle: _app.isRemote
                ? context.l.storeProfileAndBankAccountFor
                : context.l.storeBankBackupsLicenceOnlinePayments,
            scroll: true,
            child: _body(data.$4, data.$5),
          );
        },
      );

  Widget _form(Map<String, TextEditingController> controllers, List<(String, String)> fields, {required bool wide}) =>
      Wrap(spacing: 12, runSpacing: 10, children: [
        for (final (key, label) in fields)
          SizedBox(
            width: wide ? 260 : double.infinity,
            child: TextField(controller: controllers[key], decoration: InputDecoration(labelText: shown(context, label))),
          ),
      ]);

  Widget _body(List<Json> devices, Json hubStatus) {
    final wide = isWide(context);
    final store = Panel(
      title: context.l.storeProfile,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(context.l.printedAtTheTopOfEvery,
            style: TextStyles.small),
        const SizedBox(height: 10),
        _form(_store, storeFields, wide: wide),
        if (_storeError != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_storeError!)),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerRight,
            child: FilledButton(key: const Key('save-store'), onPressed: _saveStore,
                child: Text(context.l.saveStoreProfile))),
      ]),
    );
    final licences = Panel(
      title: context.l.drugLicencesPharmacist,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(context.l.theLicencesTheStateDrugsControl, style: TextStyles.small),
        const SizedBox(height: 10),
        for (final MapEntry(key: form, value: (number, upto)) in _licences.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(spacing: 12, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              SizedBox(width: wide ? 300 : double.infinity,
                  child: Text(context.l.licenceForm(form, licenceForms[form] ?? ''), style: TextStyles.small)),
              SizedBox(width: wide ? 220 : double.infinity, child: TextField(controller: number,
                  key: Key('licence-$form'), decoration: InputDecoration(labelText: context.l.formLicenceNo(form)))),
              SizedBox(width: wide ? 180 : double.infinity,
                  child: DateField(controller: upto, label: context.l.validUpTo, key: Key('licence-$form-upto'))),
            ]),
          ),
        _form(_store, pharmacistFields, wide: wide),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l.refuseScheduleHWithoutADoctor),
          subtitle: Text(context.l.offTheCounterIsWarnedAnd),
          value: _strictScheduleH,
          onChanged: (on) => setState(() => _strictScheduleH = on),
        ),
        if (_licenceError != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_licenceError!)),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerRight, child: FilledButton(key: const Key('save-licences'),
            onPressed: () => _saveStore(licences: true), child: Text(context.l.saveLicences))),
      ]),
    );
    final bank = Panel(
      title: context.l.bankDetailsForPayments,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(context.l.shownOnInvoicesAsPayTo, style: TextStyles.small),
        const SizedBox(height: 10),
        _form(_bank, bankFields, wide: wide),
        const SizedBox(height: 10),
        SizedBox(
          width: wide ? 260 : double.infinity,
          child: DropdownButtonFormField<String>(
            key: ValueKey('account-$_accountType'),
            focusNode: _accountTypeFocus,
            initialValue: _accountType,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.l.accountType),
            items: [for (final t in rules.accountTypes) DropdownMenuItem(value: t, child: Text(t))],
            onChanged: (t) => setState(() => _accountType = t ?? rules.accountTypes.first),
          ),
        ),
        if (_bankError != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_bankError!)),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerRight,
            child: FilledButton(key: const Key('save-bank'), onPressed: _saveBank, child: Text(context.l.saveBankDetails))),
      ]),
    );
    String stamp(Json d, String key) => d.str(key).isEmpty ? '—' : d.str(key).replaceAll('T', ' ').padRight(16).substring(0, 16);
    final phones = Panel(
      title: context.l.phonesTablets,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(context.l.letThePhoebixAndroidAppWork,
            style: TextStyles.small),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: 300,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l.allowPhonesAndTablets),
              value: _hubEnabled,
              onChanged: (v) => setState(() => _hubEnabled = v),
            ),
          ),
          SizedBox(width: 110, child: TextField(controller: _port, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.l.port))),
          OutlinedButton(onPressed: _saveHub, child: Text(context.l.save)),
        ]),
        if (_hubError != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_hubError!)),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(_hubLine(hubStatus), key: const Key('hub-status'),
              style: TextStyle(color: hubStatus.flag('running') ? Palette.green : Palette.muted)),
        ),
        SimpleTable(
          shrinkWrap: true,
          columns: [Col(context.l.device), Col(context.l.paired, 150), Col(context.l.lastUsed, 150),
              Col(context.l.status, 100)],
          rows: [
            for (final d in devices)
              Cells('${d['id']}', [d.str('name'), stamp(d, 'createdAt'), stamp(d, 'lastSeen'),
                shown(context, d['revokedAt'] == null ? 'Active' : 'Removed')], muted: d['revokedAt'] != null),
          ],
          selected: _selectedDevice == null ? null : '$_selectedDevice',
          onSelect: (id) => setState(() => _selectedDevice = int.tryParse(id)),
          empty: context.l.noPhonesOrTabletsPairedYet,
          compact: (row) => ListTile(dense: true, selected: row.id == '$_selectedDevice', title: Text(row.cells[0]),
              subtitle: Text(context.l.pairedLastUsed(row.cells[1], row.cells[2])), trailing: Text(row.cells[3])),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, children: [
          OutlinedButton(onPressed: _selectedDevice == null ? null : _removeDevice, child: Text(context.l.removeDevice)),
          Tooltip(
            message: hubStatus.flag('running') ? '' : context.l.turnOnAllowPhonesAndTablets,
            child: FilledButton(onPressed: hubStatus.flag('running') ? _pair : null,
                child: Text(context.l.pairAPhoneOrTablet)),
          ),
        ]),
      ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (wide)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: store),
          const SizedBox(width: 12),
          Expanded(child: bank),
        ])
      else ...[store, const SizedBox(height: 12), bank],
      const SizedBox(height: 12),
      licences,
      if (!_app.isRemote) ...[
        const SizedBox(height: 12),
        const BackupPanel(),
        if (_app.licence?.flag('required') ?? false) ...[const SizedBox(height: 12), const LicencePanel()],
        const SizedBox(height: 12),
        const HeadOfficePanel(),
        const SizedBox(height: 12),
        const PaymentsPanel(),
        const SizedBox(height: 12),
        phones,
      ],
    ]);
  }
}

/// Shows the one-time pairing QR code, and closes by itself once a phone has used it.
class _PairingDialog extends StatefulWidget {
  const _PairingDialog();

  @override
  State<_PairingDialog> createState() => _PairingDialogState();
}

class _PairingDialogState extends State<_PairingDialog> {
  late final AppState _app = AppScope.of(context, listen: false);
  String? _link;
  String _expires = '';
  String? _error;
  Set<Object?> _known = {};
  Timer? _poll;
  var _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      _known = {for (final d in await _app.api.records('devices.list')) d['id']};
      final pairing = await _app.api.record('devices.startPairing');
      final link = await _app.api.call('hub.pairingLink', {'code': pairing.str('code')});
      if (!mounted) return;
      setState(() {
        _link = '$link';
        final expires = pairing.str('expiresAt');
        _expires = expires.length >= 16 ? expires.substring(11, 16) : expires;
      });
      _poll = Timer.periodic(const Duration(seconds: 2), (_) => _check());
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = shownError(context, error.message));
    }
  }

  Future<void> _check() async {
    if (_done) return;
    try {
      final added = (await _app.api.records('devices.list')).where((d) => !_known.contains(d['id'])).firstOrNull;
      if (added != null && mounted && !_done) {
        _done = true;
        Navigator.pop(context, added.str('name'));
      }
    } on ApiError {
      // Keep waiting; the next check may succeed.
    }
  }

  Future<void> _close() async {
    _done = true;
    _poll?.cancel();
    try {
      await _app.api.call('devices.cancelPairing');
    } on ApiError {
      // The code expires by itself anyway.
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final link = _link;
    // A plain dialog that scrolls (short laptop screens); the QR image cannot be measured the way AlertDialog asks.
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(context.l.pairAPhoneOrTabletTitle, style: TextStyles.h2),
            const SizedBox(height: 12),
            Text(context.l.n1ConnectThePhoneToThis),
            const SizedBox(height: 14),
            if (_error != null)
              Text(_error!, style: TextStyles.error)
            else if (link == null)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
            else ...[
              Center(child: QrImageView(data: link, size: 240, backgroundColor: Colors.white)),
              const SizedBox(height: 10),
              Text(context.l.noCameraCopyThisTextInto, style: TextStyles.small),
              SelectableText(link, key: const Key('pairing-link'), style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 8),
              Text(context.l.theCodeWorksOnceUntil(_expires), style: TextStyles.small),
            ],
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight,
                child: TextButton(onPressed: _close, child: Text(context.l.close))),
          ]),
        ),
      ),
    );
  }
}
