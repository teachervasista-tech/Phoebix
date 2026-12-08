/// Registering a new shop: the first time Phoebix starts on a PC that has never been activated, the owner
/// gives the business, store and (optionally) bank details. They are saved as the store profile and bank
/// account, and the business and store details go to Vasista Tech's Apps Script web app, which emails them
/// and logs them in a Google Sheet so a licence key can be issued; then the activation screen follows. Bank
/// details stay on the PC. The script is tool/activation_relay.gs.
///
/// Registration is offered only while it is needed: on a licensed build, on a PC with no licence key yet and
/// no registration saved. Until then it is the one thing besides the licence an unlicensed PC may do, and it
/// writes the store profile without a sign-in, so it is refused at any other time.
///
/// An email that could not be sent (no internet) is kept and sent again on the next start or on request.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../data/database.dart';
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'catalog.dart';
import 'core.dart';
import 'licensing.dart';
import 'registration_config.dart';

/// Posts one JSON request to [url]: (HTTP status, decoded JSON reply or {}). Throws [Offline] when it cannot
/// be reached.
typedef RelayTransport = Future<(int, Rec)> Function(String url, Rec body);

/// Posts to the Apps Script web app. Apps Script runs the script, then answers a POST with a redirect to where
/// its reply waits; that address takes only GET, so the redirect is followed by hand rather than re-posted.
Future<(int, Rec)> httpRelay(String url, Rec body) async {
  final client = HttpClient()..connectionTimeout = relayTimeout;
  try {
    final post = await client.postUrl(Uri.parse(url)).timeout(relayTimeout);
    post
      ..followRedirects = false
      ..headers.set('Content-Type', 'application/json');
    post.add(utf8.encode(jsonEncode(body)));
    var response = await post.close().timeout(relayTimeout);
    final location = response.headers.value(HttpHeaders.locationHeader);
    // Not response.isRedirect: after a POST it counts only 303, and Apps Script answers 302.
    if (const {301, 302, 303, 307, 308}.contains(response.statusCode) && location != null) {
      await response.drain<void>().timeout(relayTimeout);
      final get = await client.getUrl(Uri.parse(url).resolve(location)).timeout(relayTimeout);
      response = await get.close().timeout(relayTimeout);
    }
    final text = await response.transform(utf8.decoder).join().timeout(relayTimeout);
    Object? decoded;
    try {
      decoded = text.isEmpty ? null : jsonDecode(text);
    } on FormatException {
      decoded = null;
    }
    return (response.statusCode, decoded is Map ? decoded.cast<String, Object?>() : <String, Object?>{});
  } on SocketException catch (error) {
    throw Offline(error.message);
  } on TimeoutException {
    throw const Offline('The registration service did not answer in time.');
  } on HandshakeException catch (error) {
    throw Offline(error.message);
  } on HttpException catch (error) {
    throw Offline(error.message);
  } finally {
    client.close(force: true);
  }
}

const _key = 'registration';

class RegistrationService {
  RegistrationService(this.db, {this.license, RelayTransport? transport, this.relayUrl = activationRelayUrl,
      String? computerName})
      : transport = transport ?? httpRelay,
        computerName = computerName ?? Platform.localHostname;

  final Database db;

  /// This PC's licence; null where none is needed (development builds, tests, phones): no registration then.
  final LicenseService? license;
  final RelayTransport transport;
  final String relayUrl;
  final String computerName;

  Rec? _saved() => db.read((r) => r.settings.has(_key) ? r.settings.get(_key, const {}) : null);

  /// Whether the registration screens should show: a licensed build, never activated here, not registered.
  bool get _open {
    final pc = license;
    return pc != null && !pc.ok && '${pc.last['keyHint'] ?? ''}'.isEmpty && _saved() == null;
  }

  /// {show, registered, sent, message, subject, body, to}: [show] asks for the registration screens; a saved
  /// registration that is not [sent] yet has its email text, for the shop to send themselves if need be.
  Rec status() {
    final saved = _saved();
    final sent = saved?['sent'] == true;
    return {
      'show': _open, 'registered': saved != null, 'sent': sent, 'to': activationEmail,
      'message': saved == null || sent ? '' : '${saved['error'] ?? ''}',
      if (saved != null && !sent) ...{'subject': saved['subject'], 'body': saved['body']},
    };
  }

  /// Saves the business, store and bank details and sends the email: {status} after the attempt. Details that
  /// are not valid throw [ServiceError] and save nothing; a failed send keeps the registration for [send].
  Future<Rec> submit(Rec data, {String version = ''}) async {
    if (!_open) throw const ServiceError('This computer does not need registering.');
    final business = wrap(() => rules.validateBusiness(recordOf(data['business'])));
    final current = db.read((r) => r.settings.get('store', defaultStore));
    final store = wrap(() => rules.validateRegisteredStore({...current, ...recordOf(data['store'])}));
    final bank = wrap(() => rules.validateBank(recordOf(data['bank'])));
    final fields = _fields(business, store, version);
    final subject = 'Activation request - ${store.name} - ${business['ownerName']}';
    db.write((r) {
      r.settings.put('store', store.toJson());
      r.settings.put('bank', bank.toJson());
      r.settings.put(_key, {'fields': fields, 'subject': subject, 'body': _body(fields),
          'replyTo': business['email'], 'submittedAt': utcStamp(), 'sent': false});
    });
    return send();
  }

  /// Sends the saved registration's email if it has not gone yet. Never throws for network trouble: the
  /// result's message says what went wrong.
  Future<Rec> send() async {
    final saved = _saved();
    if (saved == null || saved['sent'] == true) return status();
    String error;
    if (relayUrl.trim().isEmpty) {
      error = 'This copy of Phoebix cannot send email. Send these details to $activationEmail yourself.';
    } else {
      try {
        final (code, reply) = await transport(relayUrl, {
          'subject': saved['subject'], 'body': saved['body'], 'replyTo': saved['replyTo'], 'fields': saved['fields'],
        });
        if (code == 200 && reply['ok'] == true) {
          _update(saved, {'sent': true, 'sentAt': utcStamp(), 'error': ''});
          return status();
        }
        final reason = '${reply['error'] ?? ''}'.trim();
        error = 'The registration service refused the request (${reason.isEmpty ? 'HTTP $code' : reason}). Try '
            'again later, or send these details to $activationEmail yourself.';
      } on Offline {
        error = 'Could not send the email: no internet connection. Connect and try again, or continue; Phoebix '
            'will send it the next time it starts.';
      }
    }
    _update(saved, {'error': error});
    return status();
  }

  void _update(Rec saved, Rec changes) => db.write((r) => r.settings.put(_key, {...saved, ...changes}));

  /// The details one by one, as the Sheet's columns: what the shop typed plus this PC. Bank details stay out.
  Rec _fields(Map<String, String> business, StoreProfile store, String version) => {
        'registeredAt': nowStamp(), 'businessName': business['businessName'], 'businessType': business['businessType'],
        'ownerName': business['ownerName'], 'mobile': business['phone'], 'email': business['email'],
        'pan': business['pan'], 'storeName': store.name, 'address': store.address, 'city': store.city,
        'state': store.state, 'pincode': store.pincode, 'storePhone': store.phone, 'gstin': store.gstin,
        'drugLicense': store.drugLicense, 'computerId': '${license?.last['fingerprint'] ?? ''}',
        'computerName': computerName, 'version': version,
      };

  /// The email text.
  static String _body(Rec f) {
    String line(String label, String key) => '  $label: ${'${f[key] ?? ''}'.isEmpty ? '—' : f[key]}';
    final place = [f['city'], [f['state'], f['pincode']].where((v) => '$v'.isNotEmpty).join(' ')]
        .where((v) => '$v'.isNotEmpty)
        .join(', ');
    final version = '${f['version'] ?? ''}';
    return [
      'A new shop has registered Phoebix${version.isEmpty ? '' : ' $version'} and is waiting for a licence key.',
      '',
      'Business',
      line('Business name', 'businessName'),
      line('Business type', 'businessType'),
      line('Owner', 'ownerName'),
      line('Mobile', 'mobile'),
      line('Email', 'email'),
      line('PAN', 'pan'),
      '',
      'Store',
      line('Store name', 'storeName'),
      line('Address', 'address'),
      '  City / State / PIN: ${place.isEmpty ? '—' : place}',
      line('Phone', 'storePhone'),
      line('GSTIN', 'gstin'),
      line('Drug licence no.', 'drugLicense'),
      '',
      'Computer',
      line('Computer ID', 'computerId'),
      line('Computer name', 'computerName'),
      line('Registered at', 'registeredAt'),
    ].join('\n');
  }
}
