/// A stored row (snake_case columns, JSON in text columns) as the record the rules and reports work with
/// (camelCase keys, JSON parsed, money in paise). The branch app's database uses these for what it reads, and the
/// head-office server for the rows branches send it, so both see the same records.
library;

import 'dart:convert';

typedef Row = Map<String, Object?>;

int _int(Object? value) => value is int ? value : (value as num?)?.toInt() ?? 0;

bool _bool(Object? value) => value == 1 || value == true;

Object? _decode(Object? text) => text is String && text.isNotEmpty ? jsonDecode(text) : null;

/// Rename snake_case columns to the record's camelCase keys and parse JSON columns ('lines_json' -> 'lines').
Row? renamed(Row? row, Map<String, String> renames, {List<String> json = const []}) {
  if (row == null) return null;
  final out = Map<String, Object?>.of(row);
  for (final key in json) {
    final value = out.remove(key);
    out[key.replaceAll('_json', '')] = _decode(value) ?? <Object?>[];
  }
  for (final e in renames.entries) {
    if (out.containsKey(e.key)) out[e.value] = out.remove(e.key);
  }
  return out;
}

Row? userRecord(Row? r) => r == null
    ? null
    : {'id': r['id'], 'username': r['username'], 'name': r['name'], 'role': r['role'],
        'passwordHash': r['password_hash'], 'mustChangePassword': _bool(r['must_change_password']),
        'active': _bool(r['active']), 'createdAt': r['created_at']};

Row batchRecord(Row b) => {'id': b['id'], 'batch': b['batch'], 'expiry': b['expiry'], 'stock': b['stock'],
    'purchaseRate': b['purchase_rate'], 'distributorId': b['distributor_id']};

/// A product with its [batches] (records, soonest expiry first) and their total stock in base units.
Row productRecord(Row row, List<Row> batches) {
  final stock = batches.fold<int>(0, (sum, b) => sum + _int(b['stock']));
  return {'id': row['id'], 'name': row['name'], 'brand': row['brand'], 'category': row['category'],
      'hsn': row['hsn'], 'reorder': row['reorder'], 'price': row['price'], 'mrp': row['mrp'], 'gst': row['gst'],
      'emoji': row['emoji'], 'tone': row['tone'], 'unitsPerPack': _int(row['units_per_pack']) < 1 ? 1 : row['units_per_pack'],
      'allowLoose': _bool(row['allow_loose']), 'barcode': row['barcode'], 'manufacturer': row['manufacturer'],
      'composition': row['composition'], 'minStock': row['min_stock'], 'maxStock': row['max_stock'],
      'maxDiscount': row['max_discount'], 'centralId': row['central_id'] ?? '', 'localPrice': _bool(row['local_price']),
      'schedule': row['schedule'] ?? '', 'refillDays': row['refill_days'] ?? 0,
      'batches': batches, 'stock': stock,
      'batch': batches.isEmpty ? '' : batches.first['batch'], 'expiry': batches.isEmpty ? '' : batches.first['expiry']};
}

Row? customerRecord(Row? r) {
  final out = renamed(r, const {'drug_license': 'drugLicense'});
  if (out == null) return null;
  // Rows from before reminders have neither column: no reminders, in English.
  return out
    ..['whatsappOptIn'] = _bool(out.remove('whatsapp_opt_in'))
    ..['language'] = out['language'] ?? 'en';
}

Row saleRecord(Row r) => {
      'id': r['id'], 'seq': r['seq'], 'customerId': r['customer_id'], 'customerName': r['customer_name'],
      'date': r['date'], 'total': r['total'], 'items': r['items'], 'payment': r['payment'], 'status': r['status'],
      'earned': r['earned'], 'redeemed': r['redeemed'],
      'soldBy': r['sold_by_username'] == null
          ? null
          : {'userId': r['sold_by_id'], 'username': r['sold_by_username'], 'name': r['sold_by_name']},
      'gateway': r['gateway'], 'phonepeOrderId': r['phonepe_order_id'],
      'phonepeTransactionId': r['phonepe_transaction_id'], 'lines': _decode(r['lines_json']),
      'totals': _decode(r['totals_json']), 'doctorId': r['doctor_id'], 'doctorName': r['doctor_name'],
      'shiftId': r['shift_id'], 'cancelledBy': r['cancelled_by'], 'cancelledAt': r['cancelled_at'],
      'createdAt': r['created_at'], 'store': _decode(r['store_json']), 'register': _decode(r['register_json']),
    };

Row? distributorRecord(Row? r) =>
    renamed(r, const {'drug_license': 'drugLicense', 'drug_license_expiry': 'drugLicenseExpiry',
        'opening_balance': 'openingBalance', 'created_at': 'createdAt'});

Row? purchaseRecord(Row? row) {
  final r = renamed(row, const {'distributor_id': 'distributorId', 'distributor_name': 'distributorName',
      'invoice_no': 'invoiceNo', 'credit_used': 'creditUsed', 'created_by': 'createdBy', 'created_at': 'createdAt',
      'cancelled_by': 'cancelledBy'}, json: const ['lines_json', 'totals_json']);
  if (r != null && r['totals'] is List) r['totals'] = <String, Object?>{};
  return r;
}

Row? purchaseReturnRecord(Row? r) => renamed(r, const {'distributor_id': 'distributorId',
    'distributor_name': 'distributorName', 'created_by': 'createdBy', 'created_at': 'createdAt'}, json: const ['lines_json']);

Row? saleReturnRecord(Row? r) => renamed(r, const {'sale_id': 'saleId', 'customer_id': 'customerId',
    'customer_name': 'customerName', 'refund_mode': 'refundMode', 'shift_id': 'shiftId', 'created_by': 'createdBy',
    'created_at': 'createdAt'}, json: const ['lines_json']);

/// Money received from a credit customer or paid to a distributor.
Row? ledgerRecord(Row? r) => renamed(r, const {'party_type': 'partyType', 'party_id': 'partyId',
    'party_name': 'partyName', 'shift_id': 'shiftId', 'created_by': 'createdBy', 'created_at': 'createdAt'});

Row? shiftRecord(Row? r) => renamed(r, const {'user_id': 'userId', 'opened_at': 'openedAt', 'closed_at': 'closedAt',
    'opening_cash': 'openingCash', 'closing_cash': 'closingCash', 'expected_cash': 'expectedCash'});

/// Sorted the way the branch's database lists them: [a] before [b] when it would come first.
int newestSaleFirst(Row a, Row b) => _int(b['seq']).compareTo(_int(a['seq']));

int byName(Row a, Row b) => '${a['name']}'.compareTo('${b['name']}');

int soonestBatchFirst(Row a, Row b) {
  final byExpiry = '${a['expiry']}'.compareTo('${b['expiry']}');
  return byExpiry != 0 ? byExpiry : '${a['batch']}'.compareTo('${b['batch']}');
}
