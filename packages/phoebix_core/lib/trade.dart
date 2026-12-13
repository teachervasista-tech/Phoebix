/// Pure rules for purchases, returns, party accounts, bill import and search helpers.
/// test/domain_parity_test.dart checks every result against cases recorded from the Python app's rules.
library;

import 'errors.dart';
import 'exact.dart';
import 'json.dart';
import 'money.dart';
import 'rules.dart';
import 'text.dart';

const purchasePayments = ['Credit', 'Cash'];
const ledgerModes = ['Cash', 'UPI', 'Card', 'Bank transfer', 'Cheque'];
const returnReasons = ['Expiry', 'Near expiry', 'Damaged', 'Wrong item', 'Other'];
const refundModes = ['Cash', 'Adjust in credit'];

// ---- parties ------------------------------------------------------------------

class Distributor {
  const Distributor({this.id = '', required this.name, this.phone = '', this.email = '', this.gstin = '',
      this.drugLicense = '', this.drugLicenseExpiry = '', this.address = '', this.state = '', this.openingBalance = 0});

  factory Distributor.fromJson(Json j) => Distributor(id: j.str('id'), name: j.str('name'), phone: j.str('phone'),
      email: j.str('email'), gstin: j.str('gstin'), drugLicense: j.str('drugLicense'),
      drugLicenseExpiry: j.str('drugLicenseExpiry'), address: j.str('address'),
      state: j.str('state'), openingBalance: j.money('openingBalance'));

  final String id;
  final String name;
  final String phone;
  final String email;
  final String gstin;
  final String drugLicense;

  /// The last day the distributor's drug licence is valid ('YYYY-MM-DD'), or '' when not entered.
  final String drugLicenseExpiry;
  final String address;
  final String state;

  /// What the shop owed this distributor before using Phoebix, paise (negative: the distributor owes).
  final int openingBalance;

  Json toJson() => {if (id.isNotEmpty) 'id': id, 'name': name, 'phone': phone, 'email': email, 'gstin': gstin,
      'drugLicense': drugLicense, 'drugLicenseExpiry': drugLicenseExpiry, 'address': address, 'state': state,
      'openingBalance': openingBalance};
}

Distributor validateDistributor(Json data, {Iterable<String> existingNames = const []}) {
  final name = cleanText(data['name'], 'Distributor name', 100);
  if (name.isEmpty) throw const RuleError("Enter the distributor's name.");
  if (existingNames.map((n) => n.toLowerCase()).contains(name.toLowerCase())) {
    throw const RuleError('A distributor with this name already exists.');
  }
  final gstin = cleanText(data['gstin'], 'GSTIN', 15).toUpperCase();
  if (gstin.isNotEmpty && !gstinPattern.hasMatch(gstin)) {
    throw const RuleError('Enter a valid 15-character GSTIN or leave it blank.');
  }
  final phone = cleanText(data['phone'], 'Phone', 20);
  checkOptionalPhone(phone);
  final email = cleanText(data['email'], 'Email', 120);
  checkOptionalEmail(email);
  final expiry = cleanText(data['drugLicenseExpiry'], 'Drug licence valid up to', 10);
  return Distributor(name: name, phone: phone, email: email, gstin: gstin,
      drugLicense: cleanText(data['drugLicense'], 'Drug licence', 40),
      drugLicenseExpiry: expiry.isEmpty ? '' : validateDate(expiry, 'Drug licence valid up to'),
      address: cleanText(data['address'], 'Address', 200), state: cleanText(data['state'], 'State', 60),
      openingBalance: moneyInput(data['openingBalance'], 'Opening balance', allowNegative: true));
}

class Doctor {
  const Doctor({this.id = '', required this.name, this.phone = '', this.registration = '', this.specialty = '',
      this.address = ''});

  factory Doctor.fromJson(Json j) => Doctor(id: j.str('id'), name: j.str('name'), phone: j.str('phone'),
      registration: j.str('registration'), specialty: j.str('specialty'), address: j.str('address'));

  final String id;
  final String name;
  final String phone;
  final String registration;
  final String specialty;

  /// The clinic's address: the Schedule H1 and X registers record it.
  final String address;

  Json toJson() => {if (id.isNotEmpty) 'id': id, 'name': name, 'phone': phone, 'registration': registration,
      'specialty': specialty, 'address': address};
}

Doctor validateDoctor(Json data) {
  final name = cleanText(data['name'], "Doctor's name", 80);
  if (name.isEmpty) throw const RuleError("Enter the doctor's name.");
  final phone = cleanText(data['phone'], 'Phone', 20);
  checkOptionalPhone(phone);
  return Doctor(name: name, phone: phone, registration: cleanText(data['registration'], 'Registration no.', 40),
      specialty: cleanText(data['specialty'], 'Specialty', 60), address: cleanText(data['address'], 'Address', 200));
}

/// A payment received or made: (amount in paise, mode, note).
(int, String, String) validatePayment(Object? amount, Object? mode, [Object? note = '']) {
  final paise = moneyInput(amount, 'Amount');
  if (paise <= 0) throw const RuleError('Enter an amount greater than zero.');
  if (mode is! String || !ledgerModes.contains(mode)) throw const RuleError('Choose how the money was paid.');
  return (paise, mode, cleanText(note, 'Note', 120));
}

// ---- purchases --------------------------------------------------------------------

int _whole(Object? value, String label) {
  int number;
  try {
    final raw = value == null || value == '' ? 0 : value;
    number = raw is String ? decimalNumber(raw).toDouble().truncate() : wholeNumber(raw);
  } on FormatException {
    throw RuleError('$label must be a whole number.');
  }
  if (number < 0) throw RuleError('$label cannot be negative.');
  return number;
}

/// One line of a distributor's bill. Quantities are packs; rates are per pack, before GST. Money in paise,
/// discount in basis points.
class PurchaseLine {
  const PurchaseLine({required this.productId, required this.name, required this.batch, required this.expiry,
      required this.qty, this.free = 0, required this.rate, required this.mrp, required this.price, this.disc = 0,
      required this.gst, this.hsn = ''});

  factory PurchaseLine.fromJson(Json j) => PurchaseLine(productId: j.str('productId'), name: j.str('name'),
      batch: j.str('batch'), expiry: j.str('expiry'), qty: j.integer('qty'), free: j.integer('free'),
      rate: j.money('rate'), mrp: j.money('mrp'), price: j.money('price'), disc: j.bp('disc'), gst: j.integer('gst'),
      hsn: j.str('hsn'));

  final String productId;
  final String name;
  final String batch;
  final String expiry;
  final int qty;
  final int free;
  final int rate;
  final int mrp;
  final int price;
  final int disc;
  final int gst;
  final String hsn;

  Json toJson() => {'productId': productId, 'name': name, 'batch': batch, 'expiry': expiry, 'qty': qty,
      'free': free, 'rate': rate, 'mrp': mrp, 'price': price, 'disc': disc,
      'gst': gst, 'hsn': hsn};
}

PurchaseLine validatePurchaseLine(Json raw, Json product, {String? on}) {
  final name = product.str('name');
  final batch = cleanText(raw['batch'], 'Batch', 40);
  if (batch.isEmpty) throw RuleError('$name: enter the batch number.');
  final expiry = validateDate(raw['expiry'], '$name expiry');
  if (isExpired(expiry, on: on)) throw RuleError('$name: batch $batch is already expired.');
  final qty = _whole(raw['qty'], '$name quantity');
  final free = _whole(raw['free'], '$name free quantity');
  if (qty + free < 1) throw RuleError('$name: quantity must be at least 1.');
  final rate = moneyInput(raw['rate'], '$name purchase rate');
  // Typed values are rupees; when left blank, the product's own (paise) apply.
  final mrp = isTruthy(raw['mrp']) ? moneyInput(raw['mrp'], '$name MRP') : product.money('mrp');
  final price = isTruthy(raw['price']) ? moneyInput(raw['price'], '$name selling price') : product.money('price');
  if (mrp <= 0 || price <= 0) throw RuleError('$name: MRP and selling price must be greater than zero.');
  if (price > mrp) throw RuleError('$name: selling price cannot be higher than MRP.');
  if (rate > mrp) throw RuleError('$name: purchase rate is higher than MRP; check the bill.');
  final disc = moneyInput(raw['disc'], '$name discount'); // percent with 2 decimals, scaled like paise
  if (disc > 10000) throw RuleError('$name: discount must be 100% or less.');
  int gst;
  try {
    final value = raw['gst'] == null || raw['gst'] == '' ? product['gst'] : raw['gst'];
    gst = decimalNumber(value).toDouble().truncate();
  } on FormatException {
    throw RuleError('$name: GST must be a number.');
  }
  if (!gstRates.contains(gst)) throw RuleError('$name: GST must be 0, 5, 12, 18 or 28 percent.');
  return PurchaseLine(productId: product.str('id'), name: name, batch: batch, expiry: expiry, qty: qty, free: free,
      rate: rate, mrp: mrp, price: price, disc: disc, gst: gst, hsn: product.str('hsn'));
}

class PurchaseLineTotals {
  const PurchaseLineTotals(this.line, {required this.taxable, required this.tax, required this.amount});

  final PurchaseLine line;

  /// Paise.
  final int taxable;
  final int tax;
  final int amount;

  /// Cost per pack after line and cash discounts (GST excluded), counting free packs, paise: used for margins
  /// and as the batch's purchase rate.
  int get landed => landedRate(line.qty, line.free, taxable);

  Json toJson() => {...line.toJson(), 'taxable': taxable, 'tax': tax, 'amount': amount};
}

class PurchaseTotals {
  const PurchaseTotals({required this.lines, required this.gross, required this.lineDiscount,
      required this.cashDiscountPct, required this.cashDiscount, required this.taxable, required this.tax,
      required this.extraDiscount, required this.creditNote, required this.total, required this.byRate});

  final List<PurchaseLineTotals> lines;

  /// Paise, except cashDiscountPct (basis points).
  final int gross;
  final int lineDiscount;
  final int cashDiscountPct;
  final int cashDiscount;
  final int taxable;
  final int tax;
  final int extraDiscount;
  final int creditNote;
  final int total;

  /// GST slab ('5', '12'…) -> (taxable, tax) in paise.
  final Map<String, (int, int)> byRate;

  /// The bill's totals without its lines, as stored with a purchase.
  Json summary() => {'gross': gross, 'lineDiscount': lineDiscount, 'cashDiscountPct': cashDiscountPct,
      'cashDiscount': cashDiscount, 'taxable': taxable, 'tax': tax, 'extraDiscount': extraDiscount,
      'creditNote': creditNote, 'total': total,
      'byRate': {for (final e in byRate.entries) e.key: {'taxable': e.value.$1, 'tax': e.value.$2}}};

  Json toJson() => {'lines': [for (final l in lines) l.toJson()], ...summary()};
}

/// Distributor-bill maths. Per line: qty × rate less the line discount; the cash discount (%) applies to the
/// whole bill before GST; the extra discount and any credit note (₹) come off the total. The three bill-level
/// amounts are as typed on the form (a percentage and rupees).
PurchaseTotals purchaseTotals(List<PurchaseLine> lines, {Object? cashDiscountPct = 0, Object? extraDiscount = 0,
    Object? creditNote = 0}) {
  final cashBp = moneyInput(cashDiscountPct, 'Cash discount'); // a percentage with 2 decimals, scaled by 100
  if (cashBp > 10000) throw const RuleError('Cash discount must be 100% or less.');
  final extra = moneyInput(extraDiscount, 'Extra discount');
  final credit = moneyInput(creditNote, 'Credit note');
  var gross = Exact.zero;
  var lineDiscount = Exact.zero;
  final slabs = <String, (Exact, Exact)>{};
  final computed = <PurchaseLineTotals>[];
  for (final l in lines) {
    final amount = Exact.integer(l.rate).times(l.qty);
    final disc = Exact.integer(l.disc).over(10000);
    gross += amount;
    lineDiscount += amount * disc;
    final taxable = amount * (Exact.one - disc) * (Exact.one - Exact.integer(cashBp).over(10000));
    final tax = taxable * Exact.integer(l.gst).over(100);
    computed.add(PurchaseLineTotals(l, taxable: taxable.roundHalfUp(), tax: tax.roundHalfUp(),
        amount: (taxable + tax).roundHalfUp()));
    final slab = slabs['${l.gst}'] ?? (Exact.zero, Exact.zero);
    slabs['${l.gst}'] = (slab.$1 + taxable, slab.$2 + tax);
  }
  // As on the printed bill: the totals add up the rounded line figures.
  final taxable = computed.fold<int>(0, (sum, c) => sum + c.taxable);
  final tax = computed.fold<int>(0, (sum, c) => sum + c.tax);
  final before = taxable + tax;
  if (extra + credit > before) throw const RuleError('Extra discount and credit note are more than the bill amount.');
  return PurchaseTotals(lines: computed, gross: gross.roundHalfUp(), lineDiscount: lineDiscount.roundHalfUp(),
      cashDiscountPct: cashBp, cashDiscount: (gross - lineDiscount - Exact.integer(taxable)).roundHalfUp(),
      taxable: taxable, tax: tax, extraDiscount: extra, creditNote: credit, total: before - extra - credit,
      byRate: {for (final e in slabs.entries) e.key: (e.value.$1.roundHalfUp(), e.value.$2.roundHalfUp())});
}

/// Cost per pack (paise) of a bill line: its taxable value spread over paid and free packs.
int landedRate(int qty, int free, int taxablePaise) {
  final packs = qty + free;
  return packs == 0 ? 0 : Exact.integer(taxablePaise).over(packs).roundHalfUp();
}

/// Credit-note value of returning [units] base units at [ratePaise] per pack: (taxable, GST) in paise.
(int, int) returnValue(int units, int perPack, int ratePaise, int gst) {
  final taxable = Exact.integer(units).over(perPack < 1 ? 1 : perPack).times(ratePaise);
  return (taxable.roundHalfUp(), (taxable * Exact.integer(gst).over(100)).roundHalfUp());
}

/// What the shop owes a distributor (paise): opening balance + credit bills - payments made.
int distributorBalance(int opening, List<Json> purchases, List<Json> payments) {
  final owed = opening + purchases.where((p) => p.str('status') == 'Credit').fold<int>(0, (s, p) => s + p.money('total'));
  return owed - payments.fold<int>(0, (s, p) => s + p.money('amount'));
}

/// Unused credit from goods returned to a distributor (paise).
int creditNoteBalance(List<Json> returns, List<Json> purchases) {
  final used = purchases.where((p) => p.str('status') != 'Cancelled').fold<int>(0, (s, p) => s + p.money('creditUsed'));
  return returns.fold<int>(0, (s, r) => s + r.money('total')) - used;
}

/// What a customer owes (paise): credit bills - goods returned against them - payments received.
int customerBalance(List<Json> sales, List<Json> returns, List<Json> payments) {
  final credit = sales.where((s) => s.str('status') == 'Credit').toList();
  final creditIds = {for (final s in credit) s.str('id')};
  var owed = credit.fold<int>(0, (s, sale) => s + sale.money('total'));
  owed -= returns
      .where((r) => creditIds.contains(r.str('saleId')) && r.str('refundMode') == 'Adjust in credit')
      .fold<int>(0, (s, r) => s + r.money('total'));
  return owed - payments.fold<int>(0, (s, p) => s + p.money('amount'));
}

// ---- distributor bill import (CSV / Excel) ------------------------------------------

const importFields = [('name', 'Product name'), ('barcode', 'Barcode'), ('batch', 'Batch'), ('expiry', 'Expiry'),
    ('qty', 'Quantity'), ('free', 'Free'), ('rate', 'Rate (per pack)'), ('mrp', 'MRP'), ('disc', 'Discount %'),
    ('gst', 'GST %'), ('hsn', 'HSN'), ('pack', 'Pack')];

const _synonyms = <String, List<String>>{
  'name': ['product', 'item', 'itemname', 'productname', 'description', 'medicine', 'particulars', 'name'],
  'barcode': ['barcode', 'ean', 'gtin', 'itemcode', 'code'],
  'batch': ['batch', 'batchno', 'batchnumber', 'lot'],
  'expiry': ['expiry', 'exp', 'expdate', 'expirydate', 'expiry date'],
  'qty': ['qty', 'quantity', 'billedqty', 'billqty', 'qnty'],
  'free': ['free', 'freeqty', 'scheme', 'bonus', 'fqty'],
  'rate': ['rate', 'ptr', 'purchaserate', 'purrate', 'cost', 'netrate', 'price'],
  'mrp': ['mrp', 'maxretailprice'],
  'disc': ['disc', 'discount', 'disc%', 'discpercent', 'td', 'tradediscount'],
  'gst': ['gst', 'gst%', 'tax', 'taxrate', 'igst', 'gstrate'],
  'hsn': ['hsn', 'hsncode', 'hsnsac'],
  'pack': ['pack', 'packing', 'packsize', 'unit'],
};

String _key(String? header) => (header ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9%]'), '');

/// {field: column index} from a bill's header row; an exact synonym wins over a prefix match.
Map<String, int> guessMapping(List<String> headers) {
  final keys = headers.map(_key).toList();
  final mapping = <String, int>{};
  for (final entry in _synonyms.entries) {
    int? found;
    for (var i = 0; i < keys.length; i++) {
      if (entry.value.contains(keys[i]) && !mapping.containsValue(i)) {
        found = i;
        break;
      }
    }
    if (found == null) {
      for (var i = 0; i < keys.length; i++) {
        final k = keys[i];
        if (k.isNotEmpty && !mapping.containsValue(i) && entry.value.any((w) => w.length > 2 && k.startsWith(w))) {
          found = i;
          break;
        }
      }
    }
    if (found != null) mapping[entry.key] = found;
  }
  return mapping;
}

const _months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

/// A bill's expiry as an ISO date. Accepts MM/YY, MM/YYYY, MMM-YY, YYYY-MM(-DD) and DD/MM/YYYY. A month without
/// a day means the last day of that month, as medicine expiry is printed.
String parseExpiry(String? text) {
  final t = (text ?? '').trim();
  if (t.isEmpty) return '';
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(t)) return validateDate(t, 'Expiry');
  var m = RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})$').firstMatch(t);
  if (m != null) {
    final day = int.parse(m.group(1)!);
    final month = int.parse(m.group(2)!);
    var year = int.parse(m.group(3)!);
    if (year < 100) year += 2000;
    if (month < 1 || month > 12 || day < 1 || day > daysInMonth(year, month)) {
      throw RuleError("Expiry '$t' is not a valid date.");
    }
    return isoDate(DateTime.utc(year, month, day));
  }
  int year;
  int? month;
  m = RegExp(r'^(\d{4})[./-](\d{1,2})$').firstMatch(t);
  if (m != null) {
    year = int.parse(m.group(1)!);
    month = int.parse(m.group(2)!);
  } else {
    m = RegExp(r'^(\d{1,2}|[A-Za-z]{3})[\s./-]*(\d{2}|\d{4})$').firstMatch(t);
    if (m == null) throw RuleError("Expiry '$t' is not a date (use MM/YY or YYYY-MM-DD).");
    final monthText = m.group(1)!;
    year = int.parse(m.group(2)!);
    if (RegExp(r'^[A-Za-z]+$').hasMatch(monthText)) {
      final index = _months.indexOf(monthText.toLowerCase());
      month = index < 0 ? null : index + 1;
    } else {
      month = int.parse(monthText);
    }
    if (year < 100) year += 2000;
  }
  if (month == null || month < 1 || month > 12) throw RuleError("Expiry '$t' has no valid month.");
  return isoDate(DateTime.utc(year, month, daysInMonth(year, month)));
}

/// Spreadsheet rows to raw purchase lines through the column mapping; blank rows are skipped. Row numbers
/// count the header as row 1, as people see them in Excel.
List<Json> rowsFromTable(List<List<Object?>> rows, Map<String, int> mapping) {
  final out = <Json>[];
  for (var r = 0; r < rows.length; r++) {
    final row = rows[r];
    String cell(String field) {
      final index = mapping[field];
      if (index == null || index >= row.length || row[index] == null) return '';
      return '${row[index]}'.trim();
    }

    if (cell('name').isEmpty && cell('barcode').isEmpty) continue;
    final line = <String, Object?>{for (final (field, _) in importFields) field: cell(field)};
    line['row'] = r + 2;
    try {
      final expiry = line['expiry']! as String;
      line['expiry'] = expiry.isEmpty ? '' : parseExpiry(expiry);
      line['expiryError'] = '';
    } on RuleError catch (error) {
      line['expiryError'] = error.message;
    }
    for (final field in ['gst', 'disc']) {
      line[field] = (line[field]! as String).replaceAll('%', '').trim();
    }
    out.add(line);
  }
  return out;
}

/// The shop's product for an imported line: barcode first, then the exact name, then a unique prefix.
Json? matchProduct(List<Json> products, String? name, String? barcode, String Function(String) normalize) {
  if (barcode != null && barcode.isNotEmpty) {
    String code;
    try {
      code = normalize(barcode);
    } on RuleError {
      code = '';
    }
    for (final p in products) {
      if (code.isNotEmpty && p.str('barcode') == code) return p;
    }
  }
  final wanted = words((name ?? '').toLowerCase()).join(' ');
  if (wanted.isEmpty) return null;
  final exact = products.where((p) => p.str('name').toLowerCase() == wanted).toList();
  if (exact.length == 1) return exact.first;
  final loose = products.where((p) {
    final n = p.str('name').toLowerCase();
    return n.startsWith(wanted) || wanted.startsWith(n);
  }).toList();
  return loose.length == 1 ? loose.first : null;
}

// ---- substitutes ---------------------------------------------------------------------

/// 'Paracetamol 650mg + Caffeine' and 'caffeine, paracetamol 650 mg' give the same key.
String compositionKey(String? text) {
  final parts = (text ?? '').toLowerCase().split(RegExp(r'[+,;/&]| and '));
  final cleaned = parts
      .map((p) => words(p.replaceAllMapped(RegExp(r'(\d)\s*(mg|mcg|g|ml|iu|%)'), (m) => '${m[1]}${m[2]}')).join(' '))
      .toList()
    ..sort();
  return cleaned.where((p) => p.isNotEmpty).join('|');
}

// ---- calculator for the search box ------------------------------------------------------

/// Simple arithmetic typed into search ('120*3-15', '4 × 2.5'); null when the text is not a sum.
num? calculate(String? input) {
  final text = (input ?? '').replaceAll('x', '*').replaceAll('×', '*').replaceAll('÷', '/').replaceAll(',', '').trim();
  if (text.isEmpty || !RegExp(r'^[\d\s.+\-*/%()]+$').hasMatch(text) || !RegExp(r'\d\s*[-+*/%]').hasMatch(text)) {
    return null;
  }
  try {
    final parser = _Calc(text);
    final value = parser.parse();
    if (value == null) return null;
    return value is double ? (value * 10000).roundToDouble() / 10000 : value;
  } on FormatException {
    return null;
  }
}

/// A tiny expression parser for + - * / % ( ) with Python's results: '/' gives a decimal, '%' takes the sign
/// of the divisor, '**' and other syntax are refused.
class _Calc {
  _Calc(this.text);

  final String text;
  int pos = 0;

  num? parse() {
    final value = _sum();
    _space();
    if (pos != text.length) throw const FormatException('trailing');
    return value;
  }

  void _space() {
    while (pos < text.length && text[pos] == ' ') {
      pos++;
    }
  }

  num _sum() {
    var value = _product();
    while (true) {
      _space();
      if (pos < text.length && (text[pos] == '+' || text[pos] == '-')) {
        final op = text[pos++];
        final right = _product();
        value = op == '+' ? value + right : value - right;
      } else {
        return value;
      }
    }
  }

  num _product() {
    var value = _unary();
    while (true) {
      _space();
      if (pos < text.length && '*/%'.contains(text[pos])) {
        final op = text[pos++];
        if (op == '*' && pos < text.length && text[pos] == '*') throw const FormatException('power');
        final right = _unary();
        if (op == '*') {
          if (value.abs() * right.abs() > 1e15) throw const FormatException('too large');
          value = value * right;
        } else if (right == 0) {
          throw const FormatException('division by zero');
        } else if (op == '/') {
          value = value / right;
        } else {
          final r = value % right; // Dart's % is never negative; Python's takes the divisor's sign
          value = (right < 0 && r != 0) ? r + right : r;
        }
      } else {
        return value;
      }
    }
  }

  num _unary() {
    _space();
    if (pos < text.length && (text[pos] == '-' || text[pos] == '+')) {
      final op = text[pos++];
      final value = _unary();
      return op == '-' ? -value : value;
    }
    return _atom();
  }

  num _atom() {
    _space();
    if (pos < text.length && text[pos] == '(') {
      pos++;
      final value = _sum();
      _space();
      if (pos >= text.length || text[pos] != ')') throw const FormatException('bracket');
      pos++;
      return value;
    }
    final match = RegExp(r'\d+(\.\d*)?|\.\d+').matchAsPrefix(text, pos);
    if (match == null) throw const FormatException('number');
    pos = match.end;
    final literal = match.group(0)!;
    if (!literal.contains('.')) return int.parse(literal);
    return double.parse(literal.endsWith('.') ? '${literal}0' : literal);
  }
}
