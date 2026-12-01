/// Settings (administrators): the store profile printed on invoices, the bank account shown as "Pay to", and
/// phones & tablets (ported from phx/ui/page_settings.py).
///
/// Still to come: backup & restore and the licence (M5, with their services), and pairing a phone by QR code
/// (M4, with the hub server). The device list and the hub switch already work.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import '../../domain/json.dart';
import '../../domain/rules.dart' as rules;
import '../state.dart';
import '../tables.dart';
import '../theme.dart';
import '../widgets.dart';

const storeFields = [
  ('name', 'Store name'), ('branch', 'Branch'), ('address', 'Address'), ('city', 'City'), ('state', 'State'),
  ('pincode', 'PIN code'), ('phone', 'Phone'), ('gstin', 'GSTIN'), ('drugLicense', 'Drug licence no.'),
  ('invoicePrefix', 'Invoice prefix'),
];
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
  final _store = {for (final (k, _) in storeFields) k: TextEditingController()};
  final _bank = {for (final (k, _) in bankFields) k: TextEditingController()};
  var _accountType = rules.accountTypes.first;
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
    for (final c in [..._store.values, ..._bank.values, _port]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Fills the forms from what is saved, once per load, so a reload does not undo typing in progress.
  void _show((Json, Json, Json, List<Json>) data) {
    if (identical(data, _shown)) return;
    _shown = data;
    final (store, bank, hub, _) = data;
    for (final e in _store.entries) {
      e.value.text = store.str(e.key);
    }
    for (final e in _bank.entries) {
      e.value.text = bank.str(e.key);
    }
    _accountType = rules.accountTypes.contains(bank.str('accountType')) ? bank.str('accountType') : rules.accountTypes.first;
    _hubEnabled = hub.flag('enabled');
    _port.text = '${hub.integer('port', 8765)}';
  }

  Future<void> _saveStore() async {
    try {
      await _app.api.call('settings.saveStore', {'data': {for (final e in _store.entries) e.key: e.value.text}});
    } on ApiError catch (error) {
      setState(() => _storeError = error.message);
      return;
    }
    setState(() => _storeError = null);
    await _app.reloadStore();
    if (mounted) toast(context, 'Store profile saved.');
  }

  Future<void> _saveBank() async {
    try {
      await _app.api.call('settings.saveBank',
          {'data': {for (final e in _bank.entries) e.key: e.value.text, 'accountType': _accountType}});
    } on ApiError catch (error) {
      setState(() => _bankError = error.message);
      return;
    }
    setState(() => _bankError = null);
    if (mounted) toast(context, 'Bank details saved.');
  }

  Future<void> _saveHub() async {
    try {
      await _app.api.call('devices.saveHubSettings', {'data': {'enabled': _hubEnabled, 'port': _port.text.trim()}});
    } on ApiError catch (error) {
      setState(() => _hubError = error.message);
      return;
    }
    setState(() => _hubError = null);
    if (mounted) toast(context, 'Phones & tablets setting saved.');
  }

  Future<void> _removeDevice() async {
    final id = _selectedDevice;
    if (id == null) return;
    if (!await confirm(context, 'Remove device',
        'Remove this device? It stops working at once and must be paired again to use Phoebix.', action: 'Remove')) {
      return;
    }
    if (!mounted) return;
    final done = await guard(context, () => _app.api.call('devices.revoke', {'deviceId': id}).then((_) => true));
    if (done == true) {
      _app.dataChanged();
      if (mounted) toast(context, 'Device removed.');
    }
  }

  @override
  Widget build(BuildContext context) => Loader<(Json, Json, Json, List<Json>)>(
        load: () async => (
          await _app.api.record('settings.store'),
          await _app.api.record('settings.bank'),
          await _app.api.record('devices.hubSettings'),
          await _app.api.records('devices.list'),
        ),
        builder: (context, data, reload) {
          _show(data);
          return PageFrame(
            title: 'Settings',
            subtitle: 'Store profile, bank account for payments, and phones & tablets · administrators only',
            scroll: true,
            child: _body(data.$4),
          );
        },
      );

  Widget _form(Map<String, TextEditingController> controllers, List<(String, String)> fields, {required bool wide}) =>
      Wrap(spacing: 12, runSpacing: 10, children: [
        for (final (key, label) in fields)
          SizedBox(
            width: wide ? 260 : double.infinity,
            child: TextField(controller: controllers[key], decoration: InputDecoration(labelText: label)),
          ),
      ]);

  Widget _body(List<Json> devices) {
    final wide = isWide(context);
    final store = Panel(
      title: 'Store profile',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        const Text('Printed at the top of every invoice. Bills are a TAX INVOICE once the GSTIN is set.',
            style: TextStyles.small),
        const SizedBox(height: 10),
        _form(_store, storeFields, wide: wide),
        if (_storeError != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_storeError!, style: TextStyles.error)),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerRight,
            child: FilledButton(key: const Key('save-store'), onPressed: _saveStore, child: const Text('Save store profile'))),
      ]),
    );
    final bank = Panel(
      title: 'Bank details for payments',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        const Text("Shown on invoices as 'Pay to'. Leave all blank to show none.", style: TextStyles.small),
        const SizedBox(height: 10),
        _form(_bank, bankFields, wide: wide),
        const SizedBox(height: 10),
        SizedBox(
          width: wide ? 260 : double.infinity,
          child: DropdownButtonFormField<String>(
            key: ValueKey('account-$_accountType'),
            initialValue: _accountType,
            decoration: const InputDecoration(labelText: 'Account type'),
            items: [for (final t in rules.accountTypes) DropdownMenuItem(value: t, child: Text(t))],
            onChanged: (t) => setState(() => _accountType = t ?? rules.accountTypes.first),
          ),
        ),
        if (_bankError != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_bankError!, style: TextStyles.error)),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerRight,
            child: FilledButton(key: const Key('save-bank'), onPressed: _saveBank, child: const Text('Save bank details'))),
      ]),
    );
    String stamp(Json d, String key) => d.str(key).isEmpty ? '—' : d.str(key).replaceAll('T', ' ').padRight(16).substring(0, 16);
    final phones = Panel(
      title: 'Phones & tablets',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        const Text("Let the Phoebix Android app work on this shop's data over the shop Wi-Fi. This PC stays the master "
            'copy: bills made on a phone appear here at once. Keep Phoebix open on this PC while phones are in use.',
            style: TextStyles.small),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: 300,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Allow phones and tablets'),
              value: _hubEnabled,
              onChanged: (v) => setState(() => _hubEnabled = v),
            ),
          ),
          SizedBox(width: 110, child: TextField(controller: _port, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Port'))),
          OutlinedButton(onPressed: _saveHub, child: const Text('Save')),
        ]),
        if (_hubError != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_hubError!, style: TextStyles.error)),
        const SizedBox(height: 8),
        SimpleTable(
          shrinkWrap: true,
          columns: const [Col('Device'), Col('Paired', 150), Col('Last used', 150), Col('Status', 100)],
          rows: [
            for (final d in devices)
              Cells('${d['id']}', [d.str('name'), stamp(d, 'createdAt'), stamp(d, 'lastSeen'),
                d['revokedAt'] == null ? 'Active' : 'Removed'], muted: d['revokedAt'] != null),
          ],
          selected: _selectedDevice == null ? null : '$_selectedDevice',
          onSelect: (id) => setState(() => _selectedDevice = int.tryParse(id)),
          empty: 'No phones or tablets paired yet.',
          compact: (row) => ListTile(dense: true, selected: row.id == '$_selectedDevice', title: Text(row.cells[0]),
              subtitle: Text('paired ${row.cells[1]} · last used ${row.cells[2]}'), trailing: Text(row.cells[3])),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, children: [
          OutlinedButton(onPressed: _selectedDevice == null ? null : _removeDevice, child: const Text('Remove device')),
          const Tooltip(
            message: 'Pairing by QR code arrives with the phone app.',
            child: FilledButton(onPressed: null, child: Text('Pair a phone or tablet…')),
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
      phones,
    ]);
  }
}
