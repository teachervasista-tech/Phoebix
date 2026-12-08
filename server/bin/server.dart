/// Runs the head-office server:
///     dart run bin/server.dart --db /var/lib/phoebix/hq.sqlite3 --port 8080
/// It serves plain HTTP on localhost; put a TLS reverse proxy (Caddy, nginx) in front of it. Branches refuse a
/// head office that is not https://, except on this computer.
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:phoebix_hq_server/handler.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('db', defaultsTo: 'hq.sqlite3', help: 'The database file (made on first start).')
    ..addOption('host', defaultsTo: '127.0.0.1', help: 'Where to listen; keep localhost behind a proxy.')
    ..addOption('port', defaultsTo: '8080')
    ..addFlag('help', abbr: 'h', negatable: false);
  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    stderr.writeln('${error.message}\n${parser.usage}');
    exit(64);
  }
  if (options.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }
  final port = int.tryParse(options.option('port')!);
  if (port == null) {
    stderr.writeln('--port must be a number.');
    exit(64);
  }
  final store = HqStore.open(options.option('db')!);
  final handler = const Pipeline().addMiddleware(logRequests()).addHandler(hqHandler(store, log: stdout.writeln));
  final server = await io.serve(handler, options.option('host')!, port);
  stdout.writeln('Phoebix head office listening on http://${server.address.host}:${server.port}');
  await ProcessSignal.sigint.watch().first;
  await server.close();
  store.close();
}
