import 'dart:convert';

import 'package:phoebix_sync_protocol/sync_protocol.dart';
import 'package:test/test.dart';

/// Through JSON text and back, as it travels.
Object? wire(Map<String, Object?> json) => jsonDecode(jsonEncode(json));

void main() {
  test('a push survives the trip as JSON', () {
    final push = PushRequest([
      const Change(seq: 7, entity: Entity.sale, id: 'B-1049', at: '2026-12-08T10:00:00Z', data: {'total': 4200}),
      const Change.deleted(seq: 9, entity: Entity.offer, id: 'o3', at: '2026-12-08T10:01:00Z'),
    ], reset: true);
    final back = PushRequest.fromJson(wire(push.toJson()));
    expect(back.reset, isTrue);
    expect(back.lastSeq, 9);
    expect(back.changes.first.data, {'total': 4200});
    expect(back.changes.last.deleted, isTrue);
    expect(back.changes.last.toJson().containsKey('data'), isFalse);
  });

  test('enrolment messages survive the trip as JSON', () {
    const reply = EnrolReply(orgId: 'o1', orgName: 'Sri Sai Pharmacy', branchId: 'b1', branchName: 'KPHB', token: 't');
    expect(EnrolReply.fromJson(wire(reply.toJson())).toJson(), reply.toJson());
    const request = EnrolRequest(code: '7K4Q2M95X', branchName: 'Main', appVersion: '2.0.0');
    expect(EnrolRequest.fromJson(wire(request.toJson())).toJson(), request.toJson());
  });

  test('commands and their confirmation survive the trip as JSON', () {
    const command = Command(id: 12, kind: CommandKind.transfer, data: {'id': 'TR-0001', 'status': 'requested'});
    final back = commandsFromJson(wire({'commands': [command.toJson()]}));
    expect(back.single.toJson(), command.toJson());
    expect(ackedFromJson(wire({'ids': [12, 13]})), [12, 13]);
    expect(() => ackedFromJson({'ids': ['12']}), throwsA(isA<ProtocolError>()));
    expect(() => commandsFromJson({'commands': [{'id': 1, 'kind': 'transfer'}]}), throwsA(isA<ProtocolError>()));
  });

  test('a transfer only moves forward', () {
    expect(TransferStatus.rank(TransferStatus.inTransit), greaterThan(TransferStatus.rank(TransferStatus.cancelled)),
        reason: 'what left the shelf wins over a late cancel');
    expect(TransferStatus.rank(TransferStatus.received), greaterThan(TransferStatus.rank(TransferStatus.inTransit)));
    expect(TransferStatus.rank('odd'), -1);
  });

  test('a malformed push is refused with a reason', () {
    Matcher refused(String text) => throwsA(isA<ProtocolError>().having((e) => e.message, 'message', contains(text)));
    expect(() => PushRequest.fromJson({'changes': 'x'}), refused('changes must be a list'));
    expect(() => PushRequest.fromJson({'changes': [{'seq': 1, 'entity': 'invoice', 'id': 'a', 'op': 'upsert',
        'at': 'now', 'data': <String, Object?>{}}]}), refused("Unknown entity 'invoice'"));
    expect(() => PushRequest.fromJson({'changes': [{'seq': '1', 'entity': 'sale', 'id': 'a', 'op': 'upsert',
        'at': 'now', 'data': <String, Object?>{}}]}), refused('seq must be a whole number'));
    expect(() => PushRequest.fromJson({'changes': [{'seq': 1, 'entity': 'sale', 'id': 'a', 'op': 'upsert',
        'at': 'now'}]}), refused('data must be an object'));
    expect(() => PushRequest.fromJson({'changes': List.filled(maxChangesPerPush + 1, <String, Object?>{})}),
        refused('Too many changes'));
  });

  test('enrolment codes are read the way people type them', () {
    expect(normaliseEnrolCode('7k4-q2m-95x'), '7K4Q2M95X');
    expect(normaliseEnrolCode(' 7K4 Q2M 95X '), '7K4Q2M95X');
    expect(normaliseEnrolCode('7K4-Q2M-95'), isNull, reason: 'too short');
    expect(normaliseEnrolCode('0K4-Q2M-95X'), isNull, reason: 'zero is not in the alphabet');
    expect(formatEnrolCode('7K4Q2M95X'), '7K4-Q2M-95X');
  });
}
