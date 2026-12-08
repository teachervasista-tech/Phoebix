/// Runs the head-office server:
///     dart run bin/server.dart --db /var/lib/phoebix/hq.sqlite3 --port 8080 --web ../owner/build/web
/// --web serves the owner app's web build (flutter build web --base-href /owner/) at /owner/, on the same address
/// as its API. It serves plain HTTP on localhost; put a TLS reverse proxy (Caddy, nginx) in front of it. Branches refuse a
/// head office that is not https://, except on this computer.
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:phoebix_hq_server/handler.dart';
import 'package:phoebix_hq_server/store.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_static/shelf_static.dart';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('db', defaultsTo: 'hq.sqlite3', help: 'The database file (made on first start).')
    ..addOption('host', defaultsTo: '127.0.0.1', help: 'Where to listen; keep localhost behind a proxy.')
    ..addOption('port', defaultsTo: '8080')
    ..addOption('web', help: "The owner app's web build, served at /owner/.")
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
  final webDir = options.option('web');
  if (webDir != null && !File('$webDir/index.html').existsSync()) {
    stderr.writeln('--web: no index.html in $webDir. Build the owner app with flutter build web --base-href /owner/');
    exit(64);
  }
  final web = webDir == null ? null : createStaticHandler(webDir, defaultDocument: 'index.html');
  final store = HqStore.open(options.option('db')!);
  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addHandler(hqHandler(store, log: stdout.writeln, web: web));
  final server = await io.serve(handler, options.option('host')!, port);
  stdout.writeln('Phoebix head office listening on http://${server.address.host}:${server.port}');
  await ProcessSignal.sigint.watch().first;
  await server.close();
  store.close();
}
