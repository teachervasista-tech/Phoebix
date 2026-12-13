/// Online (UPI / card) payments: start a gateway order, then confirm it before the sale is recorded.
library;

import '../data/database.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'billing.dart';
import 'core.dart';
import 'phonepe.dart' show defaultPhonePeSettings, phonePeConfig;

/// An online payment provider (PhonePe). Amounts are paise.
abstract class PaymentGateway {
  bool get isConfigured;

  /// Start an order; returns (checkout URL for the customer, the provider's order id).
  Future<(String, String?)> createOrder(String orderId, int amount, String reference);

  /// {state: PENDING | COMPLETED | FAILED, amount, transactionId, mode}.
  Future<Rec> orderStatus(String orderId);
}

/// Used until a gateway is set up: online payments are refused with a clear message.
class NoGateway implements PaymentGateway {
  const NoGateway();

  @override
  bool get isConfigured => false;

  @override
  Future<(String, String?)> createOrder(String orderId, int amount, String reference) =>
      throw const PaymentGatewayError('Online payments are not set up.');

  @override
  Future<Rec> orderStatus(String orderId) => throw const PaymentGatewayError('Online payments are not set up.');
}

class PaymentService {
  PaymentService(this.db, this.session, this.gateway);

  final Database db;
  final Session session;
  final PaymentGateway gateway;

  bool isConfigured() => gateway.isConfigured;

  /// The PhonePe keys for Settings, without the secret (only whether one is saved).
  Rec settings() {
    session.requireAdmin();
    final c = phonePeConfig(db.read((r) => r.settings.get('phonepe', defaultPhonePeSettings)));
    return {'environment': c['environment'], 'clientId': c['clientId'], 'clientVersion': c['clientVersion'],
        'hasSecret': '${c['clientSecret']}'.isNotEmpty, 'configured': c['configured']};
  }

  /// Saves the PhonePe keys. An empty secret keeps the saved one; clearing the client ID turns PhonePe off.
  Rec saveSettings(Rec data) {
    session.requireAdmin();
    final environment = '${data['environment'] ?? 'sandbox'}';
    if (environment != 'sandbox' && environment != 'production') {
      throw const ServiceError('Choose Test (sandbox) or Live (production) for PhonePe.');
    }
    String field(String key, String label) {
      final value = '${data[key] ?? ''}'.trim();
      if (value.length > 200 || value.contains(RegExp(r'\s'))) throw ServiceError('$label looks wrong: no spaces allowed.');
      return value;
    }

    final clientId = field('clientId', 'Client ID');
    final clientVersion = field('clientVersion', 'Client version');
    final secret = field('clientSecret', 'Client secret');
    db.write((r) {
      final current = r.settings.get('phonepe', defaultPhonePeSettings);
      r.settings.put('phonepe', {
        'environment': environment, 'clientId': clientId, 'clientVersion': clientVersion,
        'clientSecret': clientId.isEmpty ? '' : secret.isNotEmpty ? secret : current['clientSecret'],
      });
    });
    return settings();
  }

  Future<Rec> start(Rec request, String method) async {
    final soldBy = session.soldBy();
    if (!rules.onlineMethods.contains(method)) throw const ServiceError('Choose UPI or Card for online payment.');
    if (!gateway.isConfigured) {
      throw const PaymentGatewayError('PhonePe is not set up. An administrator can add the PhonePe keys in Settings.');
    }
    // The prescription is checked now (not after the customer has paid) and kept with the order, so the
    // stored request stays small.
    final attachment = readAttachment(request['prescription']);
    final checked = {...request, 'date': billDate(session, request)}..remove('prescription');
    final draft = db.read((r) {
      final draft = buildDraft(r, checked);
      checkSchedules(r, draft, hasPrescription: attachment != null, on: checked['date'] as String?);
      return draft;
    });
    final orderId = 'PHX${randomHex(24).toUpperCase()}';
    final amount = draft.totals.total;
    if (amount < 100) throw const ServiceError('Online payments must be at least ₹1.');
    final (url, providerId) = await gateway.createOrder(orderId, amount, orderId);
    final intent = {'request': checked, 'method': method, 'soldBy': soldBy, 'total': amount};
    db.write((r) {
      r.payments.add(orderId, amount, intent, providerId, utcStamp());
      if (attachment != null) r.attachments.add('payment', orderId, attachment.$1, attachment.$2, utcStamp());
    });
    return {'merchantOrderId': orderId, 'redirectUrl': url, 'status': 'PENDING'};
  }

  /// Ask the gateway for the order's state; record the sale exactly once when it is COMPLETED.
  Future<Rec> check(String orderId) async {
    final payment = db.read((r) => r.payments.get(orderId));
    if (payment == null) throw const ServiceError('Payment order not found.');
    if (payment['status'] == 'COMPLETED') {
      return {'status': 'COMPLETED', 'sale': db.read((r) => r.sales.get(payment['saleId'] as String?))};
    }
    if (payment['status'] == 'RECONCILIATION_REQUIRED') {
      return {'status': payment['status'], 'message': 'This payment needs manual reconciliation.'};
    }
    final result = await gateway.orderStatus(orderId);
    if (result['state'] != 'COMPLETED') {
      db.write((r) => r.payments.setStatus(orderId, result['state']! as String, utcStamp()));
      return {'status': result['state']};
    }
    if (intOf(result['amount']) != intOf(payment['amount'])) {
      throw const PaymentGatewayError('PhonePe reports a completed payment whose amount does not match the invoice. '
          'Do not issue goods; reconcile it in the PhonePe dashboard.');
    }
    final intent = recordOf(payment['intent']);
    final request = recordOf(intent['request']);
    final mode = '${result['mode'] ?? ''}';
    final method = mode.startsWith('UPI') ? 'UPI' : mode.contains('CARD') ? 'Card' : intent['method']! as String;
    try {
      final sale = db.write((r) {
        final kept = r.attachments.forOwner('payment', orderId).firstOrNull;
        final attachment = kept == null ? null : r.attachments.content(kept['id']! as int);
        final draft = buildDraft(r, request);
        if (draft.totals.total != intOf(payment['amount'])) throw const ServiceError('The bill total changed during payment.');
        final sale = recordSale(r, draft, method, 'Paid', recordOf(intent['soldBy']),
            extra: {'gateway': 'PhonePe', 'phonepeOrderId': orderId, 'phonepeTransactionId': result['transactionId']},
            on: request['date'] as String?, attachment: attachment);
        r.payments.setStatus(orderId, 'COMPLETED', utcStamp(), saleId: sale['id']! as String);
        return sale;
      });
      return {'status': 'COMPLETED', 'sale': sale};
    } on ServiceError catch (error) {
      db.write((r) => r.payments.setStatus(orderId, 'RECONCILIATION_REQUIRED', utcStamp()));
      return {'status': 'RECONCILIATION_REQUIRED',
          'message': 'Payment completed, but the sale could not be recorded: ${error.message} '
              'Reconcile this order before dispensing.'};
    }
  }
}
