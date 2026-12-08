/// Vasista Tech's tool for the head-office server, run on the server next to its database:
///     dart run bin/admin.dart --db hq.sqlite3 create-org "Sri Sai Pharmacy"
///     dart run bin/admin.dart --db hq.sqlite3 enrol-code ORG_ID [--branch KPHB] [--hours 24]
///     dart run bin/admin.dart --db hq.sqlite3 list [ORG_ID]
///     dart run bin/admin.dart --db hq.sqlite3 revoke BRANCH_ID
///     dart run bin/admin.dart --db hq.sqlite3 add-owner ORG_ID USERNAME "Full name" [--role manager --branches ID,ID]
///     dart run bin/admin.dart --db hq.sqlite3 reset-password USERNAME
///     dart run bin/admin.dart --db hq.sqlite3 owners ORG_ID
///     dart run bin/admin.dart --db hq.sqlite3 disable-owner|enable-owner USERNAME
/// add-owner and reset-password print a temporary password, to pass on to the person; the owner app makes them
/// change it when they first sign in.
/// Only pharmacies whose licence carries the MULTI_BRANCH entitlement should get a code: the branch app checks it
/// before it sends the code.
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('db', defaultsTo: 'hq.sqlite3')
    ..addOption('branch', defaultsTo: '', help: 'enrol-code: the name the new branch gets.')
    ..addOption('hours', defaultsTo: '24', help: 'enrol-code: how long the code works.')
    ..addOption('role', defaultsTo: 'owner', allowed: ['owner', 'manager'], help: 'add-owner: what they see.')
    ..addOption('branches', defaultsTo: '', help: "add-owner: a manager's branch ids, comma-separated.");
  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    _fail(error.message, parser);
  }
  final rest = options.rest;
  if (rest.isEmpty) _fail('Name a command.', parser);
  final store = HqStore.open(options.option('db')!);
  try {
    switch (rest.first) {
      case 'create-org' when rest.length == 2:
        stdout.writeln('Created pharmacy ${rest[1]}: id ${store.createOrg(rest[1])}');
      case 'enrol-code' when rest.length == 2:
        final hours = int.tryParse(options.option('hours')!);
        if (hours == null || hours < 1) _fail('--hours must be a whole number of hours.', parser);
        final code = store.issueEnrolCode(rest[1], branchName: options.option('branch')!, valid: Duration(hours: hours));
        stdout.writeln('Enrolment code ${formatEnrolCode(code)} (one branch, valid $hours h)');
      case 'list' when rest.length == 1:
        for (final org in store.orgs()) {
          stdout.writeln('${org['id']}  ${org['name']}  (${org['branches']} branches)');
        }
      case 'list' when rest.length == 2:
        for (final b in store.branches(rest[1])) {
          stdout.writeln('${b['id']}  ${b['name']}  last push ${b['last_push_at'] ?? 'never'}  '
              '${b['records']} records${b['revoked_at'] == null ? '' : '  REVOKED ${b['revoked_at']}'}');
        }
      case 'revoke' when rest.length == 2:
        stdout.writeln(store.revoke(rest[1]) ? 'Revoked ${rest[1]}.' : 'No active branch ${rest[1]}.');
      case 'add-owner' when rest.length == 4:
        final branches = [for (final id in options.option('branches')!.split(',')) if (id.trim().isNotEmpty) id.trim()];
        final password = await store.addOwner(rest[1], rest[2], rest[3], role: options.option('role')!,
            branchIds: branches);
        stdout.writeln('Added ${rest[2]}. Temporary password: $password (they change it at first sign-in)');
      case 'reset-password' when rest.length == 2:
        stdout.writeln('Temporary password for ${rest[1]}: ${await store.resetPassword(rest[1])}');
      case 'owners' when rest.length == 2:
        for (final o in store.owners(rest[1])) {
          stdout.writeln('${o['username']}  ${o['name']}  ${o['role']}${o['branches'] == null ? '' : ' of ${o['branches']}'}'
              '${o['must_change'] == 1 ? '  (temporary password)' : ''}${o['active'] == 1 ? '' : '  DISABLED'}');
        }
      case 'disable-owner' || 'enable-owner' when rest.length == 2:
        final done = store.setOwnerActive(rest[1], active: rest.first == 'enable-owner');
        stdout.writeln(done ? 'Done.' : 'No owner-app user ${rest[1]}.');
      default:
        _fail('Unknown command or wrong number of arguments: ${rest.join(' ')}', parser);
    }
  } on ArgumentError catch (error) {
    _fail('${error.message}', parser);
  } finally {
    store.close();
  }
}

Never _fail(String message, ArgParser parser) {
  stderr.writeln('$message\n\nCommands: create-org <name> | enrol-code <org id> | list [<org id>] | revoke <branch id>\n'
      '  add-owner <org id> <username> <name> | reset-password <username> | owners <org id>\n'
      '  disable-owner <username> | enable-owner <username>\n${parser.usage}');
  exit(64);
}
