/// Registering the shop: the first screens on a new PC, before licence activation. Four steps (business, store,
/// bank account (optional), review), then the details are saved and emailed to Vasista Tech for a licence key.
/// When the email cannot be sent the shop may try again, copy the details to send themselves, or go on to
/// activation (Phoebix sends it on its next start).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api.dart';
import 'package:phoebix_core/errors.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'widgets.dart';
import 'words.dart';

const _businessFields = [
  ('businessName', 'Business name *', 'As registered, for example Sri Lakshmi Medicals'),
  ('ownerName', 'Owner name *', null),
  ('phone', 'Mobile *', null),
  ('email', 'Email *', 'Your licence key is sent here'),
  ('pan', 'PAN', null),
];
const _storeFields = [
  ('name', 'Store name *', 'Printed on bills'),
  ('address', 'Address *', null),
  ('city', 'City *', null),
  ('state', 'State *', null),
  ('pincode', 'PIN code *', null),
  ('phone', 'Store phone', null),
  ('gstin', 'GSTIN', null),
  ('drugLicense', 'Drug licence no. (Form 20) *', null),
  ('drugLicenseUpto', 'Drug licence valid up to', 'YYYY-MM-DD, as on the licence'),
];
const _bankFields = [
  ('accountHolder', 'Account holder', null),
  ('bankName', 'Bank name', null),
  ('branch', 'Branch', null),
  ('accountNumber', 'Account number', null),
  ('ifsc', 'IFSC', null),
  ('upiId', 'UPI ID', 'For customers to pay by UPI, for example store@okbank'),
];
const _steps = ['Business', 'Store', 'Bank account', 'Review'];

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _business = {for (final (k, _, _) in _businessFields) k: TextEditingController()};
  final _store = {for (final (k, _, _) in _storeFields) k: TextEditingController()};
  final _bank = {for (final (k, _, _) in _bankFields) k: TextEditingController()};
  var _businessType = rules.businessTypes.first;
  var _accountType = rules.accountTypes.first;
  var _step = 0;
  var _busy = false;
  String? _error;

  /// After submitting, when the email did not go: the saved registration's status.
  Json? _unsent;

  @override
  void dispose() {
    for (final c in [..._business.values, ..._store.values, ..._bank.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _values(Map<String, TextEditingController> fields) =>
      {for (final e in fields.entries) e.key: e.value.text};

  Json get _businessData => {..._values(_business), 'businessType': _businessType};
  Json get _bankData => {..._values(_bank), 'accountType': _accountType};

  /// Checks the step on screen with the same rules the PC applies; null when it is fine.
  String? _check(int step) {
    try {
      switch (step) {
        case 0:
          rules.validateBusiness(_businessData);
        case 1:
          rules.validateRegisteredStore(_values(_store));
        case 2:
          rules.validateBank(_bankData);
      }
      return null;
    } on RuleError catch (error) {
      return shownError(context, error.message);
    }
  }

  void _next() {
    final problem = _check(_step);
    setState(() {
      _error = problem;
      if (problem == null) _step++;
    });
  }

  void _back() => setState(() {
        _error = null;
        _step--;
      });

  Future<void> _submit() async {
    final app = AppScope.of(context, listen: false);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final status = await app.api.record('registration.submit',
          {'data': {'business': _businessData, 'store': _values(_store), 'bank': _bankData}});
      if (!mounted) return;
      if (status.flag('sent')) {
        app.registrationChanged(status);
      } else {
        setState(() => _unsent = status);
      }
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = shownError(context, error.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _retry() async {
    final app = AppScope.of(context, listen: false);
    setState(() => _busy = true);
    try {
      final status = await app.api.record('registration.send');
      if (!mounted) return;
      if (status.flag('sent')) {
        app.registrationChanged(status);
      } else {
        setState(() => _unsent = status);
      }
    } on ApiError catch (error) {
      if (mounted) setState(() => _unsent = {...?_unsent, 'message': shownError(context, error.message)});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _continue() => AppScope.of(context, listen: false).registrationChanged(_unsent!);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: FocusTraversalGroup(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                      const Text('Phoebix',
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Palette.green)),
                      const SizedBox(height: 4),
                      if (_unsent != null) ..._unsentView() else ..._stepView(),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  List<Widget> _stepView() => [
        Semantics(
          header: true,
          child: Text(context.l.registerYourPharmacy, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 4),
        Text(context.l.registrationStep(_step + 1, _steps.length, shown(context, _steps[_step])),
            key: const Key('registration-step'),
            style: TextStyles.muted),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: (_step + 1) / _steps.length, color: Palette.green),
        const SizedBox(height: 16),
        ...switch (_step) {
          0 => _businessStep(),
          1 => _fields(_store, _storeFields),
          2 => _bankStep(),
          _ => _review(),
        },
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrorNote(_error!)),
        const SizedBox(height: 18),
        Row(children: [
          if (_step > 0) TextButton(onPressed: _busy ? null : _back, child: Text(context.l.back)),
          const Spacer(),
          if (_step == 2)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                key: const Key('registration-skip-bank'),
                onPressed: () {
                  for (final c in _bank.values) {
                    c.clear();
                  }
                  _next();
                },
                child: Text(context.l.skip),
              ),
            ),
          if (_step < _steps.length - 1)
            FilledButton(key: const Key('registration-next'), onPressed: _next, child: Text(context.l.next))
          else
            FilledButton(
              key: const Key('registration-submit'),
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? context.l.sending : context.l.sendAndContinue),
            ),
        ]),
      ];

  List<Widget> _fields(Map<String, TextEditingController> controllers, List<(String, String, String?)> specs) => [
        for (final (key, label, hint) in specs)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              key: Key('registration-${specs == _storeFields ? 'store' : specs == _bankFields ? 'bank' : 'business'}-$key'),
              controller: controllers[key],
              autofocus: key == specs.first.$1,
              decoration: InputDecoration(labelText: shown(context, label),
                  helperText: hint == null ? null : shown(context, hint)),
              textInputAction: TextInputAction.next,
            ),
          ),
      ];

  List<Widget> _businessStep() => [
        Text(context.l.tellUsWhoOwnsThePharmacy),
        const SizedBox(height: 12),
        ..._fields(_business, _businessFields.sublist(0, 2)),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DropdownButtonFormField<String>(
            key: ValueKey('business-type-$_businessType'),
            initialValue: _businessType,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.l.businessType),
            items: [for (final t in rules.businessTypes) DropdownMenuItem(value: t, child: Text(t))],
            onChanged: (value) => setState(() => _businessType = value ?? _businessType),
          ),
        ),
        ..._fields(_business, _businessFields.sublist(2)),
      ];

  List<Widget> _bankStep() => [
        Text(context.l.optionalTheAccountPrintedOnBills),
        const SizedBox(height: 12),
        ..._fields(_bank, _bankFields.sublist(0, 4)),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DropdownButtonFormField<String>(
            key: ValueKey('account-type-$_accountType'),
            initialValue: _accountType,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.l.accountType),
            items: [for (final t in rules.accountTypes) DropdownMenuItem(value: t, child: Text(t))],
            onChanged: (value) => setState(() => _accountType = value ?? _accountType),
          ),
        ),
        ..._fields(_bank, _bankFields.sublist(4)),
      ];

  List<Widget> _review() {
    String given(String value) => value.trim().isEmpty ? '—' : value.trim();
    Widget section(String title, int step, List<(String, String)> rows) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(title, style: TextStyles.h2)),
              TextButton(
                onPressed: () => setState(() {
                  _error = null;
                  _step = step;
                }),
                child: Text(context.l.edit, semanticsLabel: context.l.editSection(title)),
              ),
            ]),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 150, child: Text(label, style: TextStyles.muted)),
                  Expanded(child: Text(given(value))),
                ]),
              ),
          ]),
        );
    String label(String withStar) => shown(context, withStar).replaceAll(' *', '');
    final bankGiven = _bank.values.any((c) => c.text.trim().isNotEmpty);
    return [
      section(shown(context, 'Business'), 0, [
        for (final (k, l, _) in _businessFields.sublist(0, 2)) (label(l), _business[k]!.text),
        (context.l.businessType, _businessType),
        for (final (k, l, _) in _businessFields.sublist(2)) (label(l), _business[k]!.text),
      ]),
      section(shown(context, 'Store'), 1, [for (final (k, l, _) in _storeFields) (label(l), _store[k]!.text)]),
      section(shown(context, 'Bank account'), 2, bankGiven
          ? [for (final (k, l, _) in _bankFields) (shown(context, l), _bank[k]!.text), (context.l.accountType,
              _accountType)]
          : [('Bank account', context.l.notGiven)]),
      Text(context.l.sendAndContinueEmailsTheseDetails(AppScope.of(context).registration?.str('to') ?? 'Vasista Tech'),
          style: TextStyles.small),
    ];
  }

  List<Widget> _unsentView() {
    final status = _unsent!;
    return [
      Semantics(
        header: true,
        child: Text(context.l.registrationSavedEmailNotSent,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      ),
      const SizedBox(height: 12),
      ErrorNote(status.str('message', context.l.theRegistrationEmailCouldNotBe)),
      const SizedBox(height: 12),
      Text(context.l.yourDetailsAreSavedOnThis(status.str('to'))),
      const SizedBox(height: 18),
      Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: [
        TextButton(onPressed: () => copyRegistration(context, status), child: Text(context.l.copyDetails)),
        OutlinedButton(
          key: const Key('registration-retry'),
          onPressed: _busy ? null : _retry,
          child: Text(_busy ? context.l.sending : context.l.tryAgain),
        ),
        FilledButton(
          key: const Key('registration-continue'),
          onPressed: _busy ? null : _continue,
          child: Text(context.l.continueToActivation),
        ),
      ]),
    ];
  }
}

/// Puts the unsent registration email (to, subject and text) on the clipboard.
Future<void> copyRegistration(BuildContext context, Json status) async {
  await Clipboard.setData(ClipboardData(
      text: 'To: ${status.str('to')}\nSubject: ${status.str('subject')}\n\n${status.str('body')}'));
  if (context.mounted) toast(context, context.l.registrationDetailsCopiedPasteThemInto);
}
