/// The hub's self-signed TLS certificate. Phones pin its SHA-256 fingerprint (from the pairing QR code), so no
/// certificate authority is involved and nobody else on the network can pose as the PC.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart' as crypto;

const certFile = 'hub-cert.pem';
const keyFile = 'hub-key.pem';

class HubCertificate {
  const HubCertificate(this.certificatePem, this.keyPem);

  final String certificatePem;
  final String keyPem;

  /// SHA-256 of the certificate (DER), lower-case hex: what a phone checks.
  String get fingerprint => fingerprintOfDer(derOfPem(certificatePem));

  SecurityContext context() => SecurityContext()
    ..useCertificateChainBytes(utf8.encode(certificatePem))
    ..usePrivateKeyBytes(utf8.encode(keyPem));
}

List<int> derOfPem(String pem) => base64.decode(pem
    .split('\n')
    .map((l) => l.trim())
    .where((l) => l.isNotEmpty && !l.startsWith('-----'))
    .join());

String fingerprintOfDer(List<int> der) => crypto.sha256.convert(der).toString();

/// The certificate in [folder], made the first time (an EC P-256 key, valid for 10 years).
HubCertificate ensureCertificate(String folder) {
  final cert = File('$folder${Platform.pathSeparator}$certFile');
  final key = File('$folder${Platform.pathSeparator}$keyFile');
  if (cert.existsSync() && key.existsSync()) return HubCertificate(cert.readAsStringSync(), key.readAsStringSync());
  final pair = CryptoUtils.generateEcKeyPair();
  final private = pair.privateKey as ECPrivateKey;
  final public = pair.publicKey as ECPublicKey;
  final csr = X509Utils.generateEccCsrPem({'CN': 'Phoebix Hub'}, private, public);
  final random = Random.secure();
  final serial = (BigInt.from(random.nextInt(1 << 30) + 1) << 32) + BigInt.from(random.nextInt(1 << 32));
  final pem = X509Utils.generateSelfSignedCertificate(private, csr, 3650,
      serialNumber: '$serial', notBefore: DateTime.now().toUtc().subtract(const Duration(days: 1)));
  Directory(folder).createSync(recursive: true);
  key.writeAsStringSync(CryptoUtils.encodeEcPrivateKeyToPem(private));
  cert.writeAsStringSync(pem);
  return HubCertificate(pem, key.readAsStringSync());
}
