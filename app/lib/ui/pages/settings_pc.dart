/// The Settings panels that belong to the PC alone: backups and
/// restore, the licence, the head office, and the PhonePe keys for online payments. A phone working on the PC's data does
/// not show them.
library;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import '../../platform/files.dart';
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';

String _when(String stamp) => stamp.isEmpty ? '' : stamp.replaceAll('T', ' ').padRight(16).substring(0, 16);

String _size(int bytes) =>
    bytes >= 1024 * 1024 ? '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB' : '${(bytes / 1024).ceil()} KB';

// ---- backups ------------------------------------------------------------------------------------------------

class BackupPanel extends StatefulWidget {
  const BackupPanel({super.key});

  @override
  State<BackupPanel> createState() => _BackupPanelState();
}

class _BackupPanelState extends State<BackupPanel> {
  late final AppState _app = AppScope.of(context, listen: false);
  final _local = TextEditingController();
  final _cloud = TextEditingController();
  final _keep = TextEditingController();
  var _auto = true;
  Object? _shown;
  String? _error;
  var _busy = false;
  var _version = 0;

  @override
  void dispose() {
    for (final c in [_local, _cloud, _keep]) {
      c.dispose();
    }
    super.dispose();
  }

  void _show((Json, List<String>) data) {
    if (identical(data, _shown)) return;
    _shown = data;
    final s = data.$1;
    _local.text = s.str('localDir');
    _cloud.text = s.str('cloudDir');
    _keep.text = '${s.integer('keep', 30)}';
    _auto = s['auto'] != false;
  }

  Json get _values => {'localDir': _local.text, 'cloudDir': _cloud.text, 'keep': _keep.text, 'auto': _auto};

  Future<bool> _save({bool quiet = false}) async {
    try {
      await _app.api.call('backup.saveSettings', {'data': _values});
    } on ApiError catch (error) {
      setState(() => _error = error.message);
      return false;
    }
    setState(() => _error = null);
    if (!quiet && mounted) toast(context, 'Backup settings saved.');
    return true;
  }

  Future<void> _browse(TextEditingController target, String title) async {
    // Backups are a PC feature, where the chosen folder is a plain file path.
    final folder = await FilePicker.pickDirectory(dialogTitle: title);
    if (folder != null && folder.isScheme('file')) setState(() => target.text = folder.toFilePath());
  }

  Future<void> _backupNow() async {
    if (!await _save(quiet: true) || !mounted) return;
    setState(() => _busy = true);
    try {
      final result = await guard(context, () => _app.api.record('backup.now'));
      if (result == null || !mounted) return;
      if (result.str('cloudError').isNotEmpty) {
        await showMessage(context, 'Backup saved on this PC only',
            'Saved: ${result.str('file')}\n\nThe copy to the cloud folder failed: ${result.str('cloudError')}');
      } else {
        toast(context, 'Backup saved${result['cloudFile'] != null ? ' (and copied to the cloud folder)' : ''}.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      _refresh();
    }
  }

  void _refresh() => setState(() => _version++);

  Future<void> _openFolder(String folder) async {
    final problem = await openPath(folder);
    if (problem != null && mounted) toast(context, 'No backups have been saved yet.');
  }

  Future<void> _restore() async {
    final backups = await guard(context, () => _app.api.records('backup.list'));
    if (backups == null || !mounted) return;
    final path = await showDialog<String>(context: context, builder: (_) => _RestoreDialog(backups));
    if (path == null || !mounted) return;
    if (!await confirm(context, 'Restore backup',
        'Replace ALL current data with this backup?\n\n${path.split(RegExp(r'[\\/]')).last}\n\nA safety backup of the '
        'current data is taken first. Everyone, phones included, signs in again afterwards.',
        action: 'Restore')) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    final result = await guard(context, () => _app.api.record('backup.restore', {'path': path}));
    if (mounted) setState(() => _busy = false);
    if (result == null || !mounted) return;
    await showMessage(context, 'Backup restored',
        'The data is now as it was in the backup. Sign in again to continue.\n\nSafety backup of the data before '
        'the restore:\n${result.str('safetyBackup')}');
    await _app.signOut();
  }

  @override
  Widget build(BuildContext context) => Loader<(Json, List<String>)>(
        reloadKey: _version,
        load: () async => (
          await _app.api.record('backup.settings'),
          [for (final s in (await _app.api.call('backup.cloudSuggestions')) as List? ?? const []) '$s'],
        ),
        builder: (context, data, reload) {
          _show(data);
          final (settings, suggestions) = data;
          final wide = isWide(context);
          final lastOk = settings.str('lastOk');
          final status = lastOk.isEmpty
              ? 'No backup has been taken yet.'
              : 'Last backup ${_when(lastOk)} · ${settings.str('lastStatus')}';
          Widget folder(String label, TextEditingController c, String hint, String title) => SizedBox(
                width: wide ? 540 : double.infinity,
                child: TextField(
                  controller: c,
                  decoration: InputDecoration(
                    labelText: label,
                    hintText: hint,
                    suffixIcon: IconButton(tooltip: 'Browse…', icon: const Icon(Icons.folder_open_outlined),
                        onPressed: () => _browse(c, title)),
                  ),
                ),
              );
          return Panel(
            title: 'Backups',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              const Text('Phoebix saves a copy of all data every day and when it closes. A cloud folder (Google Drive '
                  'or OneDrive for desktop) keeps a copy away from this PC too.', style: TextStyles.small),
              const SizedBox(height: 10),
              Wrap(spacing: 12, runSpacing: 10, children: [
                folder('Backup folder', _local, settings.str('effectiveLocalDir'), 'Choose the backup folder'),
                folder('Cloud folder (optional)', _cloud, 'e.g. a folder inside Google Drive or OneDrive',
                    'Choose a cloud-synced folder'),
              ]),
              if (suggestions.isNotEmpty && _cloud.text.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final s in suggestions)
                      ActionChip(label: Text('Use $s'), onPressed: () => setState(() => _cloud.text = s)),
                  ]),
                ),
              const SizedBox(height: 10),
              Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                SizedBox(width: 160, child: TextField(controller: _keep, keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Backups to keep'))),
                SizedBox(
                  width: 380,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Back up automatically'),
                    subtitle: const Text('Once a day, and when Phoebix closes'),
                    value: _auto,
                    onChanged: (v) => setState(() => _auto = v),
                  ),
                ),
              ]),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_error!)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(status, key: const Key('backup-status'),
                    style: TextStyle(color: settings.str('lastStatus').startsWith('OK') ? Palette.green : Palette.muted)),
              ),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: [
                OutlinedButton(onPressed: _busy ? null : _restore, child: const Text('Restore a backup…')),
                OutlinedButton(onPressed: () => _openFolder(settings.str('effectiveLocalDir')),
                    child: const Text('Open backup folder')),
                OutlinedButton(onPressed: _busy ? null : _save, child: const Text('Save backup settings')),
                FilledButton(key: const Key('backup-now'), onPressed: _busy ? null : _backupNow,
                    child: Text(_busy ? 'Working…' : 'Back up now')),
              ]),
            ]),
          );
        },
      );
}

/// Pick a backup to restore: one of the saved ones, or any backup file.
class _RestoreDialog extends StatelessWidget {
  const _RestoreDialog(this.backups);

  final List<Json> backups;

  Future<void> _other(BuildContext context) async {
    final file = await FilePicker.pickFile(dialogTitle: 'Choose a Phoebix backup', type: FileType.custom,
        allowedExtensions: const ['zip', 'sqlite3']);
    if (file?.path != null && context.mounted) Navigator.pop(context, file!.path);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Restore a backup'),
        content: SizedBox(
          width: 560,
          height: 360,
          child: SimpleTable(
            columns: const [Col('Backup'), Col('Where', 70), Col('Saved', 140), Col.right('Size', 80)],
            rows: [
              for (final b in backups)
                Cells(b.str('path'), [b.str('name'), b.str('where'), _when(b.str('modified')), _size(b.integer('size'))]),
            ],
            onSelect: (path) => Navigator.pop(context, path),
            empty: 'No backups found in the backup folders.',
            compact: (row) => ListTile(dense: true, title: Text(row.cells[0]),
                subtitle: Text('${row.cells[1]} · ${row.cells[2]} · ${row.cells[3]}'),
                onTap: () => Navigator.pop(context, row.id)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          OutlinedButton(onPressed: () => _other(context), child: const Text('Choose another file…')),
        ],
      );
}

// ---- licence ------------------------------------------------------------------------------------------------

class LicencePanel extends StatefulWidget {
  const LicencePanel({super.key});

  @override
  State<LicencePanel> createState() => _LicencePanelState();
}

class _LicencePanelState extends State<LicencePanel> {
  var _busy = false;

  Future<void> _check() async {
    final app = AppScope.of(context, listen: false);
    setState(() => _busy = true);
    await app.checkLicence(online: true);
    if (!mounted) return;
    setState(() => _busy = false);
    final online = (app.licence ?? const <String, Object?>{}).str('lastOnline');
    toast(context, online.isNotEmpty && DateTime.tryParse(online) != null &&
            DateTime.now().toUtc().difference(DateTime.parse(online)).inMinutes < 2
        ? 'Licence checked online.'
        : 'Could not reach the licence server; using the saved licence.');
  }

  Future<void> _deactivate() async {
    final app = AppScope.of(context, listen: false);
    if (!await confirm(context, 'Deactivate this computer',
        "Release this computer's licence so it can be activated on another computer?\n\nPhoebix will ask for the "
        'licence key the next time it is used here. Needs internet.', action: 'Deactivate')) {
      return;
    }
    if (!mounted) return;
    final status = await guard(context, () => app.api.record('license.deactivate'));
    if (status != null) app.licenceChanged(status);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).licence ?? const <String, Object?>{};
    final renew = s.str('renewBy');
    final expiry = s.str('licenseExpiry');
    final lines = [
      '${s.flag('ok') ? '✔ Licensed' : '✖ ${s.str('message')}'}${s.str('licenseName').isEmpty ? '' : ' · ${s.str('licenseName')}'}',
      'Licence key ${s.str('keyHint', '—')} · computer ID ${s.str('fingerprint', '—')}',
      'Licence valid until ${expiry.isEmpty ? 'no expiry' : expiry.substring(0, expiry.length.clamp(0, 10))} · works '
          'offline until ${renew.isEmpty ? '—' : renew.substring(0, renew.length.clamp(0, 10))} · last online check '
          '${s.str('lastOnline').isEmpty ? 'never' : _when(s.str('lastOnline'))}',
    ];
    return Panel(
      title: 'Licence',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(lines.join('\n'), key: const Key('licence-status')),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: [
          OutlinedButton(onPressed: _busy ? null : _deactivate, child: const Text('Deactivate this computer…')),
          FilledButton(onPressed: _busy ? null : _check, child: Text(_busy ? 'Checking…' : 'Check licence now')),
        ]),
      ]),
    );
  }
}

// ---- head office --------------------------------------------------------------------------------------------

/// Connecting this PC, as one branch of a pharmacy group, to the group's head office; then how sending goes.
/// A licence without branches sees why it cannot connect, and nothing else.
class HeadOfficePanel extends StatefulWidget {
  const HeadOfficePanel({super.key});

  @override
  State<HeadOfficePanel> createState() => _HeadOfficePanelState();
}

class _HeadOfficePanelState extends State<HeadOfficePanel> {
  late final AppState _app = AppScope.of(context, listen: false);
  final _server = TextEditingController();
  final _code = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _server.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(String method, Map<String, Object?> args, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _app.api.call(method, args);
      _code.clear();
      if (mounted) toast(context, done);
      // Connected or disconnected, or new transfers fetched: the menu's Transfers entry follows.
      await _app.reloadTransfers();
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
      _app.dataChanged();
    }
  }

  Future<void> _disconnect() async {
    if (!await confirm(context, 'Disconnect from the head office',
        'Stop sending this branch\'s bills, stock and accounts to the head office?\n\nNothing is deleted here. To '
        'connect again you need a new enrolment code.', action: 'Disconnect')) {
      return;
    }
    await _run('hq.disconnect', const {}, 'Disconnected from the head office.');
  }

  @override
  Widget build(BuildContext context) => Loader<Json>(
        load: () => _app.api.record('hq.status'),
        builder: (context, s, reload) {
          final wide = isWide(context);
          Widget field(Widget child) => SizedBox(width: wide ? 300 : double.infinity, child: child);
          final List<Widget> body;
          if (!s.flag('available') && !s.flag('enrolled')) {
            body = [Text(s.str('reason'), key: const Key('hq-unavailable'), style: TextStyles.muted)];
          } else if (!s.flag('enrolled')) {
            body = [
              const Text('For a pharmacy with several branches: this computer sends its bills, stock and accounts to '
                  'the head office, where the owner sees every branch together. Billing never waits for it, and '
                  'works offline as before.', style: TextStyles.small),
              const SizedBox(height: 10),
              Wrap(spacing: 12, runSpacing: 10, children: [
                field(TextField(key: const Key('hq-server'), controller: _server,
                    decoration: const InputDecoration(labelText: 'Head-office address', hintText: 'https://…'))),
                field(TextField(key: const Key('hq-code'), controller: _code,
                    decoration: const InputDecoration(labelText: 'Enrolment code', hintText: '7K4-Q2M-95X'),
                    onSubmitted: (_) => _run('hq.enrol', {'server': _server.text, 'code': _code.text},
                        'Connected to the head office.'))),
              ]),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_error!)),
              const SizedBox(height: 10),
              Align(alignment: Alignment.centerRight, child: FilledButton(
                key: const Key('hq-connect'),
                onPressed: _busy ? null : () => _run('hq.enrol', {'server': _server.text, 'code': _code.text},
                    'Connected to the head office.'),
                child: Text(_busy ? 'Connecting…' : 'Connect'),
              )),
            ];
          } else {
            final pending = s.integer('pending');
            final last = s.str('lastPushAt');
            body = [
              Text(
                [
                  '✔ Connected to ${s.str('orgName')} as ${s.str('branchName')}',
                  'Last sent ${last.isEmpty ? 'never' : _when(last)} · '
                      '${pending == 0 ? 'nothing waiting' : '$pending changes waiting'} · ${s.str('server')}',
                ].join('\n'),
                key: const Key('hq-status'),
              ),
              if (s.str('lastError').isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.str('lastError'),
                    key: const Key('hq-last-error'), style: const TextStyle(color: Palette.coral))),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_error!)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: [
                OutlinedButton(onPressed: _busy ? null : _disconnect, child: const Text('Disconnect…')),
                FilledButton(key: const Key('hq-sync'),
                    onPressed: _busy ? null : () => _run('hq.syncNow', const {}, 'Sent to the head office.'),
                    child: Text(_busy ? 'Sending…' : 'Sync now')),
              ]),
            ];
          }
          return Panel(title: 'Head office',
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: body));
        },
      );
}

// ---- online payments ----------------------------------------------------------------------------------------

class PaymentsPanel extends StatefulWidget {
  const PaymentsPanel({super.key});

  @override
  State<PaymentsPanel> createState() => _PaymentsPanelState();
}

class _PaymentsPanelState extends State<PaymentsPanel> {
  late final AppState _app = AppScope.of(context, listen: false);
  final _clientId = TextEditingController();
  final _version = TextEditingController();
  final _secret = TextEditingController();
  var _environment = 'sandbox';
  final _environmentFocus = FocusNode(); // kept: the dropdown is rebuilt (new key) on each choice
  Object? _shown;
  String? _error;

  @override
  void dispose() {
    _environmentFocus.dispose();
    for (final c in [_clientId, _version, _secret]) {
      c.dispose();
    }
    super.dispose();
  }

  void _show(Json s) {
    if (identical(s, _shown)) return;
    _shown = s;
    _clientId.text = s.str('clientId');
    _version.text = s.str('clientVersion');
    _secret.clear();
    _environment = s.str('environment', 'sandbox');
  }

  Future<void> _save() async {
    try {
      await _app.api.call('payments.saveSettings', {'data': {
        'environment': _environment, 'clientId': _clientId.text, 'clientVersion': _version.text,
        'clientSecret': _secret.text,
      }});
    } on ApiError catch (error) {
      setState(() => _error = error.message);
      return;
    }
    setState(() => _error = null);
    _app.dataChanged();
    if (mounted) toast(context, 'PhonePe settings saved.');
  }

  @override
  Widget build(BuildContext context) => Loader<Json>(
        load: () => _app.api.record('payments.settings'),
        builder: (context, s, reload) {
          _show(s);
          final wide = isWide(context);
          Widget field(Widget child) => SizedBox(width: wide ? 260 : double.infinity, child: child);
          return Panel(
            title: 'Online payments (PhonePe)',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              const Text('UPI and card payments at the counter through PhonePe. Enter the keys from the PhonePe '
                  'business dashboard (Developer settings). Use Test until a payment has gone through.',
                  style: TextStyles.small),
              const SizedBox(height: 10),
              Wrap(spacing: 12, runSpacing: 10, children: [
                field(DropdownButtonFormField<String>(
                  key: ValueKey('phonepe-env-$_environment'),
                  focusNode: _environmentFocus,
                  initialValue: _environment,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Mode'),
                  items: const [
                    DropdownMenuItem(value: 'sandbox', child: Text('Test (sandbox)')),
                    DropdownMenuItem(value: 'production', child: Text('Live (production)')),
                  ],
                  onChanged: (v) => setState(() => _environment = v ?? 'sandbox'),
                )),
                field(TextField(controller: _clientId, decoration: const InputDecoration(labelText: 'Client ID'))),
                field(TextField(controller: _version, decoration: const InputDecoration(labelText: 'Client version'))),
                field(TextField(
                  controller: _secret,
                  obscureText: true,
                  decoration: InputDecoration(labelText: 'Client secret',
                      hintText: s.flag('hasSecret') ? 'Saved · type to replace' : null),
                )),
              ]),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_error!)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  s.flag('configured')
                      ? 'On: the New Sale page offers UPI and card payments through PhonePe '
                          '(${s.str('environment') == 'production' ? 'live' : 'test mode'}).'
                      : 'Off: enter all three keys to take UPI and card payments through PhonePe.',
                  key: const Key('phonepe-status'),
                  style: TextStyle(color: s.flag('configured') ? Palette.green : Palette.muted),
                ),
              ),
              Align(alignment: Alignment.centerRight,
                  child: FilledButton(key: const Key('save-phonepe'), onPressed: _save, child: const Text('Save PhonePe settings'))),
            ]),
          );
        },
      );
}
