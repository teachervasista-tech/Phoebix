/// Users (administrators): sign-in accounts for staff. Every sale is stamped with who made it.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';

const roles = ['staff', 'admin'];

/// A role as people say it.
const roleLabels = {'staff': 'Staff', 'admin': 'Administrator'};

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  String? _selected;

  static const columns = [Col('Login ID', 150), Col('Name'), Col('Role', 90), Col('Status', 100), Col('Password', 220)];

  Future<void> _add() async {
    final app = AppScope.of(context, listen: false);
    Json? created;
    await showForm(context,
        title: 'New user',
        submitText: 'Create user',
        note: 'The user must choose their own password at first sign-in.',
        fields: const [
          FieldSpec('username', 'Login ID *', hint: 'letters, digits, dot, dash or underscore'),
          FieldSpec('name', 'Full name *'),
          FieldSpec('role', 'Role', kind: FieldKind.choice, options: roles, optionLabels: roleLabels, initial: 'staff'),
          FieldSpec('password', 'Temporary password *', kind: FieldKind.password),
        ],
        onSubmit: (v) async => created = await app.api.record('users.create',
            {'username': v['username'], 'name': v['name'], 'role': v['role'], 'password': v['password']}));
    if (created == null || !mounted) return;
    app.dataChanged();
    toast(context, '${created!.str('username')} can now sign in with the temporary password.');
  }

  Future<void> _edit(List<Json> users) async {
    final app = AppScope.of(context, listen: false);
    final user = users.where((u) => '${u['id']}' == _selected).firstOrNull;
    if (user == null) {
      toast(context, 'Select a user first.');
      return;
    }
    Json? saved;
    await showForm(context,
        title: 'Edit ${user.str('username')}',
        submitText: 'Save changes',
        note: 'A reset password is temporary: the user chooses their own at the next sign-in.',
        fields: [
          FieldSpec('name', 'Full name', initial: user.str('name')),
          FieldSpec('role', 'Role', kind: FieldKind.choice, options: roles, optionLabels: roleLabels,
              initial: user.str('role')),
          FieldSpec('status', 'Status', kind: FieldKind.choice, options: const ['Active', 'Disabled'],
              initial: user.flag('active') ? 'Active' : 'Disabled'),
          const FieldSpec('newPassword', 'Reset password (optional)', kind: FieldKind.password),
        ],
        onSubmit: (v) async => saved = await app.api.record('users.update', {
              'userId': user['id'], 'name': v['name'], 'role': v['role'], 'active': v['status'] == 'Active',
              'newPassword': (v['newPassword'] ?? '').isEmpty ? null : v['newPassword'],
            }));
    final updated = saved;
    if (updated == null || !mounted) return;
    app
      ..userChanged(updated)
      ..dataChanged();
    toast(context, '${updated.str('username')} saved.');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context, listen: false);
    return Loader<List<Json>>(
      load: () => app.api.records('users.list'),
      builder: (context, users, reload) {
        final rows = [
          for (final u in users)
            Cells('${u['id']}', [u.str('username'), u.str('name'), roleLabels[u.str('role')] ?? u.str('role'), u.flag('active') ? 'Active' : 'Disabled',
              u.flag('mustChangePassword') ? 'Must change at next sign-in' : 'Set'], muted: !u.flag('active')),
        ];
        return PageFrame(
          title: 'Users',
          subtitle: 'Login IDs for staff — every sale is stamped with the signed-in user',
          actions: [
            PageAction('Edit / reset password', _selected == null ? null : () => _edit(users), icon: Icons.edit_outlined),
            PageAction('New user', _add, primary: true),
          ],
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: SimpleTable(
              columns: columns,
              rows: rows,
              selected: _selected,
              onSelect: (id) => setState(() => _selected = id),
              onOpen: (id) {
                setState(() => _selected = id);
                _edit(users);
              },
              compact: (row) => ListTile(
                title: Text('${row.cells[1]} (@${row.cells[0]})',
                    style: TextStyle(color: row.muted ? Palette.muted : Palette.ink)),
                subtitle: Text('${row.cells[2]} · ${row.cells[3]} · password ${row.cells[4].toLowerCase()}'),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ),
        );
      },
    );
  }
}
