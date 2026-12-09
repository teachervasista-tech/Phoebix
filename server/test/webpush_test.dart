import 'dart:convert';

import 'package:phoebix_hq_server/webpush.dart';
import 'package:pointycastle/export.dart' as pc;
import 'package:test/test.dart';

void main() {
  test('a message is encrypted exactly as RFC 8291 Appendix A shows', () {
    final body = encryptPush(
      unb64url('V2hlbiBJIGdyb3cgdXAsIEkgd2FudCB0byBiZSBhIHdhdGVybWVsb24'),
      userAgentKey: unb64url('BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcxaOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4'),
      authSecret: unb64url('BTBZMqHH6r4Tts7J_aSIgg'),
      senderKey: unb64url('yfWPiYE-n46HLnH0KqZOF1fJJU3MYrct3AELtAQ-oRw'),
      salt: unb64url('DGv6ra1nlYgDCS1FRnbzlw'),
    );
    const header = 'DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A8';
    const ciphertext = '8pfeW0KbunFT06SuDKoJH9Ql87S1QUrdirN6GcG7sFz1y1sqLgVi1VhjVkHsUoEsbI_0LpXMuGvnzQ';
    expect(body, [...unb64url(header), ...unb64url(ciphertext)]);
    expect(b64url(body), startsWith('DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27ml'));
  });

  test('the VAPID header is a JWT for the push service, signed with the public key it names', () {
    final keys = VapidKeys.generate();
    expect(isPublicKey(keys.publicKey), isTrue);
    expect(VapidKeys.fromJson(keys.toJson()).publicKeyText, keys.publicKeyText);
    final header = keys.authorization(Uri.parse('https://fcm.googleapis.com/fcm/send/abc123?x=1'),
        subject: 'mailto:support@example.com', now: DateTime.utc(2026, 12, 8, 9));
    final match = RegExp(r'^vapid t=([^.]+)\.([^.]+)\.([^,]+), k=(.+)$').firstMatch(header)!;
    expect(match.group(4), keys.publicKeyText);
    expect(jsonDecode(utf8.decode(unb64url(match.group(1)!))), {'typ': 'JWT', 'alg': 'ES256'});
    expect(jsonDecode(utf8.decode(unb64url(match.group(2)!))), {
      'aud': 'https://fcm.googleapis.com', 'exp': DateTime.utc(2026, 12, 8, 21).millisecondsSinceEpoch ~/ 1000,
      'sub': 'mailto:support@example.com',
    });
    final signature = unb64url(match.group(3)!);
    expect(signature, hasLength(64));
    BigInt n(List<int> b) => b.fold(BigInt.zero, (a, x) => (a << 8) | BigInt.from(x));
    final params = pc.ECDomainParameters('secp256r1');
    final verifier = pc.ECDSASigner(pc.SHA256Digest())
      ..init(false, pc.PublicKeyParameter<pc.ECPublicKey>(pc.ECPublicKey(params.curve.decodePoint(keys.publicKey), params)));
    expect(verifier.verifySignature(utf8.encode('${match.group(1)}.${match.group(2)}'),
        pc.ECSignature(n(signature.sublist(0, 32)), n(signature.sublist(32)))), isTrue);
  });

  test('a push goes to the endpoint encrypted, with the headers push services need', () async {
    final keys = VapidKeys.generate();
    final browser = VapidKeys.generate();
    late Map<String, String> sentHeaders;
    late List<int> sentBody;
    final status = await sendPush(
      PushTarget(endpoint: 'https://push.example.com/send/1', p256dh: browser.publicKeyText, auth: b64url(List.filled(16, 7))),
      {'title': 'Pan-D is low at KPHB'},
      keys: keys, subject: 'mailto:support@example.com', now: DateTime.utc(2026, 12, 8),
      transport: (endpoint, headers, body) async {
        expect(endpoint.toString(), 'https://push.example.com/send/1');
        sentHeaders = headers;
        sentBody = body;
        return 201;
      },
    );
    expect(status, 201);
    expect(sentHeaders, allOf(containsPair('content-encoding', 'aes128gcm'), containsPair('ttl', '86400')));
    expect(sentHeaders['authorization'], startsWith('vapid t='));
    expect(utf8.decode(sentBody, allowMalformed: true), isNot(contains('Pan-D')));
    expect(sentBody.length, 16 + 4 + 1 + 65 + utf8.encode('{"title":"Pan-D is low at KPHB"}').length + 1 + 16);
  });
}
