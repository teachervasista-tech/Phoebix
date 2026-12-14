/// Alerts: a branch that stopped syncing, stock expiring or low at a branch, a drug licence lapsing, a bill cancelled,
/// a large refund.
/// Conditions stay open until they clear; the head office raises them as the branches sync. Opening the page marks
/// them seen. On the web build, this browser can be notified of new ones (push.dart); owners set the refund
/// that is raised.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../api.dart';
import '../state.dart';
import 'common.dart';
import 'words.dart';

IconData alertIcon(String kind) => switch (kind) {
      'silent' => Icons.cloud_off_outlined,
      'expiring' => Icons.hourglass_bottom,
      'low' => Icons.trending_down,
      'licence' => Icons.verified_outlined,
      'cancelled' => Icons.cancel_outlined,
      'refund' => Icons.currency_rupee,
      _ => Icons.notifications_outlined,
    };

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  var _openOnly = false;
  var _version = 0;

  OwnerState get _state => OwnerScope.of(context, listen: false);

  /// The alerts, marked seen: the badge goes.
  Future<Json> _load() async {
    final data = await _state.api.alerts();
    final alerts = data.objects('alerts');
    if (data.integer('unread') > 0 && alerts.isNotEmpty) await _state.api.markAlertsSeen(alerts.first.integer('id'));
    _state.seeAlerts(0);
    return data;
  }

  Future<void> _settings() async {
    final saved = await showDialog<bool>(context: context, builder: (_) => const _SettingsDialog());
    if (saved == true && mounted) toast(context, context.l.alertSettingsSaved);
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        title: context.l.alerts,
        subtitle: context.l.whatNeedsALookAtThe,
        actions: [
          PageAction(context.l.refresh, () => setState(() => _version++), icon: Icons.refresh),
          if (_state.isOwner) PageAction(context.l.settings, _settings, icon: Icons.tune),
        ],
        child: Loader(
          reloadKey: _version,
          load: _load,
          builder: (context, data, reload) {
            final all = data.objects('alerts');
            final shown = _openOnly ? all.where((a) => a.flag('open')).toList() : all;
            final seen = data.integer('seenThrough');
            final now = data.str('now');
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                for (final (open, label) in [(false, context.l.all), (true, context.l.openNow)])
                  ChoiceChip(label: Text(label), selected: _openOnly == open,
                      onSelected: (_) => setState(() => _openOnly = open)),
                if (_state.push.supported && data.str('pushKey').isNotEmpty) _PushSwitch(data.str('pushKey')),
              ]),
              gap(context, 12),
              Expanded(
                child: Panel(
                  padding: EdgeInsets.zero,
                  child: shown.isEmpty
                      ? EmptyNote(_openOnly ? context.l.nothingOpenEveryBranchIsSyncing
                          : context.l.noAlertsInTheLast30)
                      : ListView.separated(
                          itemCount: shown.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) => _AlertTile(shown[i], now: now, isNew: shown[i].integer('id') > seen),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(context.l.openAlertsStayUntilTheyClear, style: TextStyles.small),
              ),
            ]);
          },
        ),
      );
}

class _AlertTile extends StatelessWidget {
  const _AlertTile(this.alert, {required this.now, required this.isNew});

  final Json alert;
  final String now;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final open = alert.flag('open');
    final resolved = alert.str('resolvedAt');
    final cleared = freshness(now, resolved, context.l);
    final when = resolved.isEmpty ? freshness(now, alert.str('createdAt'), context.l) : context.l.cleared(cleared);
    final title = Text(alert.str('title'),
        style: TextStyle(fontWeight: isNew ? FontWeight.w700 : FontWeight.w500, color: resolved.isEmpty ? null : Palette.muted));
    return ListTile(
      leading: Icon(alertIcon(alert.str('kind')), color: open || isNew ? Palette.coral : Palette.muted),
      title: isNew
          ? Row(children: [
              Flexible(child: title),
              const SizedBox(width: 8),
              Badge(label: Text(context.l.newWord), backgroundColor: Palette.coral),
            ])
          : title,
      subtitle: Text('${alert.str('detail')}\n${alert.obj('branch').str('name')} · $when${open ? ' · open' : ''}'),
      isThreeLine: true,
    );
  }
}

/// Notify this browser of new alerts, or stop.
class _PushSwitch extends StatefulWidget {
  const _PushSwitch(this.pushKey);

  final String pushKey;

  @override
  State<_PushSwitch> createState() => _PushSwitchState();
}

class _PushSwitchState extends State<_PushSwitch> {
  bool? _on;
  var _busy = false;

  OwnerState get _state => OwnerScope.of(context, listen: false);

  @override
  void initState() {
    super.initState();
    _state.push.endpoint().then((endpoint) {
      if (mounted) setState(() => _on = endpoint != null);
    }, onError: (Object _) {
      if (mounted) setState(() => _on = false);
    });
  }

  Future<void> _set(bool on) async {
    setState(() => _busy = true);
    try {
      if (on) {
        await _state.api.subscribePush(await _state.push.subscribe(widget.pushKey));
      } else {
        final endpoint = await _state.push.unsubscribe();
        if (endpoint != null) await _state.api.unsubscribePush(endpoint);
      }
      if (mounted) setState(() => _on = on);
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        await _state.sessionEnded();
      } else if (mounted) {
        await showMessage(context, context.l.notifications, shownError(context, error.message));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Switch(value: _on ?? false, onChanged: _on == null || _busy ? null : _set),
        Text(context.l.notifyThisBrowser),
      ]);
}

/// The refund amount that is raised (owners only).
class _SettingsDialog extends StatefulWidget {
  const _SettingsDialog();

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  final _refund = TextEditingController();
  var _loaded = false;
  var _busy = false;
  String _error = '';

  OwnerState get _state => OwnerScope.of(context, listen: false);

  @override
  void initState() {
    super.initState();
    _state.api.alertSettings().then((settings) {
      final paise = settings.integer('refundOver');
      if (mounted) {
        setState(() {
          _refund.text = paise == 0 ? '' : (paise % 100 == 0 ? '${paise ~/ 100}' : rupees(paise).toStringAsFixed(2));
          _loaded = true;
        });
      }
    }, onError: (Object error) {
      if (mounted) setState(() => _error = shownError(context, '$error'));
    });
  }

  @override
  void dispose() {
    _refund.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await _state.api.saveAlertSettings(_refund.text.trim());
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        if (mounted) Navigator.pop(context);
        await _state.sessionEnded();
      } else if (mounted) {
        setState(() => _error = shownError(context, error.message));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.l.alertSettings),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              controller: _refund,
              enabled: _loaded && !_busy,
              decoration: InputDecoration(labelText: context.l.raiseRefundsOfOrMore, prefixText: '₹ '),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onSubmitted: (_) => _save(),
            ),
            gap(context, 8),
            Text(context.l.leaveItEmptyToStopRefund, style: TextStyles.small),
            if (_error.isNotEmpty) ...[gap(context, 8), ErrorNote(_error)],
          ]),
        ),
        actions: [
          TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(context.l.cancel)),
          FilledButton(onPressed: _loaded && !_busy ? _save : null, child: Text(context.l.save)),
        ],
      );
}
