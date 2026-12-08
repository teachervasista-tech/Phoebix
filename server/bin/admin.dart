/// Vasista Tech's tool for the head-office server, run on the server next to its database:
///     dart run bin/admin.dart --db hq.sqlite3 create-org "Sri Sai Pharmacy"
///     dart run bin/admin.dart --db hq.sqlite3 enrol-code ORG_ID [--branch KPHB] [--hours 24]
///     dart run bin/admin.dart --db hq.sqlite3 list [ORG_ID]
///     dart run bin/admin.dart --db hq.sqlite3 revoke BRANCH_ID
/// Only pharmacies whose licence carries the MULTI_BRANCH entitlement should get a code: the branch app checks it
/// before it sends the code.
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('db', defaultsTo: 'hq.sqlite3')
    ..addOption('branch', defaultsTo: '', help: 'enrol-code: the name the new branch gets.')
    ..addOption('hours', defaultsTo: '24', help: 'enrol-code: how long the code works.');
  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    _fail(error.message, parser);
  }
  final rest = options.rest;
  if (rest.isEmpty) _fail('Name a command: create-org, enrol-code, list or revoke.', parser);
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
  stderr.writeln('$message\n\nCommands: create-org <name> | enrol-code <org id> | list [<org id>] | revoke <branch id>'
      '\n${parser.usage}');
  exit(64);
}
