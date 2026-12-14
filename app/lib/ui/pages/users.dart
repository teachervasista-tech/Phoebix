/// Users (administrators): sign-in accounts for staff. Every sale is stamped with who made it.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';
import '../words.dart';

const roles = ['staff', 'admin'];

/// A role as people say it.
Map<String, String> roleLabels(BuildContext context) => {'staff': context.l.staff, 'admin': context.l.administrator};

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  String? _selected;

  List<Col> get columns => [Col(context.l.loginId, 150), Col(context.l.name), Col(context.l.role, 90),
      Col(context.l.status, 100), Col(context.l.password, 220)];

  Future<void> _add() async {
    final app = AppScope.of(context, listen: false);
    Json? created;
    await showForm(context,
        title: context.l.newUser,
        submitText: context.l.createUser,
        note: context.l.theUserMustChooseTheirOwn,
        fields: [
          FieldSpec('username', context.l.loginIdRequired, hint: context.l.lettersDigitsDotDashOrUnderscore),
          FieldSpec('name', context.l.fullNameRequired),
          FieldSpec('role', context.l.role, kind: FieldKind.choice, options: roles, optionLabels: roleLabels(context),
              initial: 'staff'),
          FieldSpec('password', context.l.temporaryPasswordRequired, kind: FieldKind.password),
        ],
        onSubmit: (v) async => created = await app.api.record('users.create',
            {'username': v['username'], 'name': v['name'], 'role': v['role'], 'password': v['password']}));
    if (created == null || !mounted) return;
    app.dataChanged();
    toast(context, context.l.canNowSignInWithThe(created!.str('username')));
  }

  Future<void> _edit(List<Json> users) async {
    final app = AppScope.of(context, listen: false);
    final user = users.where((u) => '${u['id']}' == _selected).firstOrNull;
    if (user == null) {
      toast(context, context.l.selectAUserFirst);
      return;
    }
    Json? saved;
    await showForm(context,
        title: context.l.editUser(user.str('username')),
        submitText: context.l.saveChanges,
        note: context.l.aResetPasswordIsTemporaryThe,
        fields: [
          FieldSpec('name', context.l.fullName, initial: user.str('name')),
          FieldSpec('role', context.l.role, kind: FieldKind.choice, options: roles, optionLabels: roleLabels(context),
              initial: user.str('role')),
          FieldSpec('status', context.l.status, kind: FieldKind.choice, options: const ['Active', 'Disabled'],
              optionLabels: shownAll(context, const ['Active', 'Disabled']),
              initial: user.flag('active') ? 'Active' : 'Disabled'),
          FieldSpec('newPassword', context.l.resetPasswordOptional, kind: FieldKind.password),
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
    toast(context, context.l.userSaved(updated.str('username')));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context, listen: false);
    return Loader<List<Json>>(
      load: () => app.api.records('users.list'),
      builder: (context, users, reload) {
        final rows = [
          for (final u in users)
            Cells('${u['id']}', [u.str('username'), u.str('name'), roleLabels(context)[u.str('role')] ?? u.str('role'), shown(context, u.flag('active') ? 'Active' : 'Disabled'),
              u.flag('mustChangePassword') ? context.l.mustChangeAtNextSignIn : context.l.setWord],
                  muted: !u.flag('active')),
        ];
        return PageFrame(
          title: context.l.users,
          subtitle: context.l.loginIdsForStaffEverySale,
          actions: [
            PageAction(context.l.editResetPassword, _selected == null ? null : () => _edit(users),
                icon: Icons.edit_outlined),
            PageAction(context.l.newUser, _add, primary: true),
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
                subtitle: Text(context.l.userTile(row.cells[2], row.cells[3], row.cells[4].toLowerCase())),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ),
        );
      },
    );
  }
}
