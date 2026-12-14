/// Branch staff: each branch's accounts as it last sent them, and the changes an owner (or a manager, for the
/// branches given to them) makes: a new account, switching one off or on, a new temporary password. Each reaches the
/// branch at its next sync; until then it shows as on its way. A temporary password is shown once, to hand over.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart' show BranchUser;
import 'package:phoebix_ui_kit/tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../api.dart';
import '../state.dart';
import 'common.dart';
import 'words.dart';

String roleLabel(BuildContext context, String role) => role == 'admin' ? context.l.administrator : context.l.cashier;

/// A change on its way to a branch, in words.
String waitingLabel(BuildContext context, Json change) {
  final username = change.str(BranchUser.username);
  return switch (change.str(BranchUser.action)) {
    BranchUser.add => context.l.newAccount(username, change.str('name'), roleLabel(context,
        change.str('role')).toLowerCase()),
    BranchUser.setActive => change.flag('active') ? context.l.switchOn(username) : context.l.switchOff(username),
    BranchUser.resetPassword => context.l.newPasswordFor(username),
    _ => context.l.aChangeTo(username),
  };
}

/// Shows the temporary password for [username] once, to hand over.
Future<void> showTemporaryPassword(BuildContext context, String username, String branch, String password) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l.temporaryPassword),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.l.giveThisTemporaryPassword(username)),
          gap(context, 8),
          SelectableText(password, style: TextStyles.h2),
          gap(context, 8),
          Text(context.l.itWorksAtOnceTheBranch(branch, username), style: TextStyles.muted),
        ]),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.l.done))],
      ),
    );

class StaffPage extends StatefulWidget {
  const StaffPage({super.key});

  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  var _version = 0;

  OwnerState get _state => OwnerScope.of(context, listen: false);

  void _reload() => setState(() => _version++);

  Future<void> _failed(ApiError error) async {
    if (error.needsSignIn) {
      await _state.sessionEnded();
    } else if (mounted) {
      await showMessage(context, context.l.staff, shownError(context, error.message));
    }
  }

  Future<void> _add() async {
    final reply = await Navigator.of(context)
        .push<Json>(MaterialPageRoute(builder: (_) => const AddStaffPage()));
    if (reply == null || !mounted) return;
    _reload();
    await showTemporaryPassword(context, reply.str('username'), reply.str('branchName'), reply.str('password'));
  }

  /// What can be done to [user] at [branch]: switch it off or on, or give it a new password.
  Future<void> _change(Json branch, Json user) async {
    final username = user.str('username');
    final branchName = branch.str('name');
    final active = user.flag('active');
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l.at(username, branchName)),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'active'),
              child: Text(active ? context.l.switchOff2 : context.l.switchOn2)),
          SimpleDialogOption(onPressed: () => Navigator.pop(context, 'password'), child: Text(context.l.newPassword)),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    try {
      if (choice == 'active') {
        if (active &&
            !await confirm(context, context.l.switchOff3(username), context.l.cannotSignInAtOnceIt(username,
                branchName), action: context.l.switchOff2)) {
          return;
        }
        await _state.api.setStaffActive(branch.str('id'), username, active: !active);
        if (!mounted) return;
        toast(context, active ? context.l.isSwitchedOffAtSNext(username, branchName)
            : context.l.isSwitchedOnAtSNext(username, branchName));
        _reload();
      } else {
        if (!await confirm(context, context.l.newPasswordFor(username),
            context.l.giveANewTemporaryPasswordTheir(username, branchName), action: context.l.newPassword)) {
          return;
        }
        final reply = await _state.api.resetStaffPassword(branch.str('id'), username);
        if (!mounted) return;
        _reload();
        await showTemporaryPassword(context, username, branchName, reply.str('password'));
      }
    } on ApiError catch (error) {
      await _failed(error);
    }
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        title: context.l.branchStaff,
        subtitle: context.l.theAccountsAtEachBranchAs,
        actions: [PageAction(context.l.addStaff, _add, primary: true)],
        child: Loader(
          reloadKey: _version,
          load: _state.api.staff,
          builder: (context, data, reload) {
            final branches = data.objects('branches');
            if (branches.isEmpty) return EmptyNote(context.l.noBranchesYouLookAfterYet);
            return ListView(children: [
              for (final b in branches) ...[
                Panel(
                  title: context.l.lastSent2(b.str('name'), freshness(data.str('now'), b['lastPushAt'], context.l)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    SimpleTable(
                      shrinkWrap: true,
                      columns: [Col(context.l.username, 150), Col(context.l.name), Col(context.l.role, 120), Col('', 190)],
                      rows: [
                        for (final u in b.objects('users'))
                          Cells(u.str('username'), [
                            u.str('username'), u.str('name'), roleLabel(context, u.str('role')),
                            !u.flag('active') ? context.l.switchedOff
                                : u.flag('mustChange') ? context.l.mustChooseAPassword : context.l.active,
                          ], muted: !u.flag('active')),
                      ],
                      empty: context.l.hasNotSentItsAccountsYet(b.str('name')),
                      onSelect: (username) => _change(b, b.objects('users').firstWhere((u) => u.str('username') == username)),
                      compact: (row) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${row.cells[1]} (${row.cells[0]})'),
                        subtitle: Text('${row.cells[2]} · ${row.cells[3]}'),
                        onTap: () => _change(b, b.objects('users').firstWhere((u) => u.str('username') == row.id)),
                      ),
                    ),
                    for (final w in b.objects('waiting'))
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(context.l.onItsWay2(waitingLabel(context, w)), style: TextStyles.muted),
                      ),
                  ]),
                ),
                gap(context, 12),
              ],
            ]);
          },
        ),
      );
}

/// A new staff account at one of the branches the person looks after. Pops with {username, password, branchName}.
class AddStaffPage extends StatefulWidget {
  const AddStaffPage({super.key});

  @override
  State<AddStaffPage> createState() => _AddStaffPageState();
}

class _AddStaffPageState extends State<AddStaffPage> {
  final _username = TextEditingController();
  final _name = TextEditingController();
  List<Json> _branches = const [];
  String? _branch;
  var _role = 'staff';
  var _busy = false;
  var _error = '';

  @override
  void dispose() {
    _username.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final state = OwnerScope.of(context, listen: false);
    if (_branch == null) {
      setState(() => _error = context.l.chooseTheBranch);
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final reply = await state.api.addStaff(branch: _branch!, username: _username.text.trim(), name: _name.text.trim(),
          role: _role);
      if (!mounted) return;
      final branchName = _branches.firstWhere((b) => b.str('id') == _branch).str('name');
      Navigator.of(context).pop(<String, Object?>{...reply, 'branchName': branchName});
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        await state.sessionEnded();
        return;
      }
      if (mounted) setState(() => _error = shownError(context, error.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.l.addStaff)),
        body: Loader(
          load: OwnerScope.of(context, listen: false).api.me,
          builder: (context, me, _) {
            _branches = me.objects('branches');
            if (_branches.length == 1) _branch ??= _branches.single.str('id');
            return _form(context);
          },
        ),
      );

  Widget _form(BuildContext context) => PageFrame(
          title: context.l.addStaff,
          subtitle: context.l.aNewAccountAtABranch,
          scroll: true,
          child: Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 12, runSpacing: 12, children: [
                SizedBox(
                  width: 280,
                  child: DropdownButtonFormField<String>(
                    initialValue: _branch,
                    decoration: InputDecoration(labelText: context.l.branch),
                    items: [
                      for (final b in _branches) DropdownMenuItem(value: b.str('id'), child: Text(b.str('name'))),
                    ],
                    onChanged: (id) => setState(() => _branch = id),
                  ),
                ),
                SizedBox(width: 280, child: TextField(controller: _name,
                    decoration: InputDecoration(labelText: context.l.fullName))),
                SizedBox(width: 280, child: TextField(controller: _username,
                    decoration: InputDecoration(labelText: context.l.username, helperText: context.l.lettersDigits))),
                SizedBox(
                  width: 280,
                  child: DropdownButtonFormField<String>(
                    initialValue: _role,
                    decoration: InputDecoration(labelText: context.l.role),
                    items: [
                      DropdownMenuItem(value: 'staff', child: Text(context.l.cashier)),
                      DropdownMenuItem(value: 'admin', child: Text(context.l.administrator)),
                    ],
                    onChanged: (role) => setState(() => _role = role ?? _role),
                  ),
                ),
              ]),
              if (_error.isNotEmpty) ...[gap(context, 8), ErrorNote(_error)],
              gap(context, 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _save,
                  icon: const Icon(Icons.person_add_alt_outlined),
                  label: Text(context.l.addAccount),
                ),
              ),
            ]),
          ),
        );
}
