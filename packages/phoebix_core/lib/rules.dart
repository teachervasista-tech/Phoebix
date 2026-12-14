/// Pure business rules for sales: validation, packs and loose units, batch allocation, bill and GST maths.
/// test/domain_parity_test.dart checks every result against cases recorded from the Python app's rules.
library;

import 'barcodes.dart';
import 'compliance.dart';
import 'reminders.dart';
import 'errors.dart';
import 'exact.dart';
import 'json.dart';
import 'models.dart';
import 'money.dart';
import 'text.dart';

const gstRates = [0, 5, 12, 18, 28];
const paymentMethods = ['Cash', 'UPI', 'Card', 'Credit'];
const onlineMethods = ['UPI', 'Card'];
const accountTypes = ['Current', 'Savings', 'Overdraft', 'Cash credit'];
const nearExpiryDays = 90;
const saleUnits = ['pack', 'loose'];
const maxUnitsPerPack = 1000;

final usernamePattern = RegExp(r'^[A-Za-z0-9._-]{3,32}$');
final gstinPattern = RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z]\dZ[A-Z0-9]$');
final ifscPattern = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');

/// Loyalty tier from lifetime spend (paise).
String tierFor(int spentPaise) => spentPaise >= 1000000 ? 'Gold' : spentPaise >= 500000 ? 'Silver' : 'Member';

bool isExpired(String expiry, {String? on}) => expiry.compareTo(on ?? today()) < 0;

bool isNearExpiry(String expiry, {String? on}) => expiry.compareTo(addDays(on ?? today(), nearExpiryDays)) <= 0;

String initialsFor(String name) {
  final parts = words(name).take(2).map((w) => String.fromCharCode(w.runes.first));
  final initials = parts.join().toUpperCase();
  return initials.isEmpty ? '?' : initials;
}

// ---- contact details --------------------------------------------------------

/// Throws unless [phone] is blank or has 10-13 digits.
void checkOptionalPhone(String phone) {
  final count = digitsOf(phone).length;
  if (phone.isNotEmpty && (count < 10 || count > 13)) {
    throw const RuleError('Enter a valid phone number (10-13 digits) or leave it blank.');
  }
}

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Throws unless [email] is blank (or the '—' placeholder) or looks like name@domain.in.
void checkOptionalEmail(String email) {
  if (email.isNotEmpty && email != '—' && !_emailPattern.hasMatch(email)) {
    throw const RuleError('Enter a valid email address or leave it blank.');
  }
}

// ---- customers -------------------------------------------------------------

/// A new customer's details from the form; phones already in use are refused (last 10 digits compared).
Customer validateCustomer(Json data, {Iterable<String> existingPhones = const []}) {
  final name = cleanText(data['name'], 'Name', 80);
  if (name.isEmpty) throw const RuleError("Enter the customer's name.");
  final phone = cleanText(data['phone'], 'Phone', 20);
  final phoneDigits = digitsOf(phone);
  if (phoneDigits.length < 10 || phoneDigits.length > 13) {
    throw const RuleError('Enter a valid phone number (10-13 digits).');
  }
  String last10(String digits) => digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  if (existingPhones.map((p) => last10(digitsOf(p))).contains(last10(phoneDigits))) {
    throw const RuleError('A customer with this phone number already exists.');
  }
  final gstin = cleanText(data['gstin'], 'GSTIN', 15).toUpperCase();
  if (gstin.isNotEmpty && !gstinPattern.hasMatch(gstin)) {
    throw const RuleError('Enter a valid 15-character GSTIN or leave it blank.');
  }
  final email = cleanText(data['email'], 'Email', 120);
  checkOptionalEmail(email);
  final optIn = data['whatsappOptIn'] == 'Yes' || data['whatsappOptIn'] == true;
  if (optIn && whatsappNumber(phone) == null) {
    throw const RuleError('Refill reminders go to a WhatsApp mobile: enter a 10-digit Indian mobile number.');
  }
  final language = cleanText(data['language'], 'Language', 4);
  if (language.isNotEmpty && !reminderLanguages.containsKey(language)) {
    throw const RuleError('Choose English or Telugu for reminders.');
  }
  return Customer(name: name, phone: phone, email: email.isEmpty ? '—' : email,
      address: cleanText(data['address'], 'Address', 200), state: cleanText(data['state'], 'State', 60),
      gstin: gstin, drugLicense: cleanText(data['drugLicense'], 'Drug license', 40), initials: initialsFor(name),
      whatsappOptIn: optIn, language: language.isEmpty ? 'en' : language);
}

// ---- packs, loose units and stock ----------------------------------------------

/// Price of one sale unit, paise: a full pack, or one loose unit (pack price / units per pack).
int unitPrice(Product product, String unit) =>
    unit == 'loose' ? paiseExact(product.price).over(product.packSize).roundHalfUp() : product.price;

/// Stock is held in base units (tablets); a pack uses units-per-pack of them.
int baseQty(Product product, String unit, int qty) => unit == 'loose' ? qty : qty * product.packSize;

/// '4 strips + 3 tabs' for a base-unit count; a plain number for single-unit packs.
String formatStock(int units, int perPack) {
  final per = perPack < 1 ? 1 : perPack;
  if (per == 1) return '$units';
  final packs = (units / per).floor();
  final loose = units - packs * per;
  final parts = <String>[];
  if (packs != 0 || loose == 0) parts.add('$packs strip${packs != 1 ? 's' : ''}');
  if (loose != 0) parts.add('$loose tab${loose != 1 ? 's' : ''}');
  return parts.join(' + ');
}

/// Unit name on bills: 'tab' for loose, 'strip' for multi-unit packs, blank for single items.
String unitLabel(String unit, [int perPack = 1]) => unit == 'loose' ? 'tab' : (perPack > 1 ? 'strip' : '');

int parseUnitsPerPack(Object? value) {
  int n;
  try {
    n = isTruthy(value) ? wholeNumber(value) : 1;
  } on FormatException {
    throw const RuleError('Units per pack must be a whole number.');
  }
  if (n < 1 || n > maxUnitsPerPack) throw const RuleError('Units per pack must be between 1 and $maxUnitsPerPack.');
  return n;
}

bool isLowStock(Product product) => product.stock <= product.reorder * product.packSize;

// ---- products and stock receipts --------------------------------------------------

/// Selling price and MRP (paise), checked: both above zero, price not over MRP.
(int, int) validatePrices(Object? price, Object? mrp) {
  Exact p, m;
  try {
    p = decimalNumber(price);
    m = decimalNumber(mrp);
  } on FormatException {
    throw const RuleError('Price and MRP must be numbers.');
  }
  if (p <= Exact.zero || m <= Exact.zero) throw const RuleError('Price and MRP must be greater than zero.');
  if (p > m) throw const RuleError('Selling price cannot be higher than MRP.');
  return (p.times(100).roundHalfUp(), m.times(100).roundHalfUp());
}

/// A new product from the form. Opening stock is typed in packs and returned in base units.
class NewProduct {
  const NewProduct(this.product, {required this.batch, required this.expiry, required this.stock});

  final Product product;
  final String batch;
  final String expiry;

  /// Opening stock in base units.
  final int stock;

  Json toJson() => {...product.toJson(), 'batch': batch, 'expiry': expiry, 'stock': stock}..remove('batches');
}

NewProduct validateProduct(Json data, {String? on}) {
  final name = cleanText(data['name'], 'Product name', 120);
  if (name.isEmpty) throw const RuleError('Enter the product name.');
  final unitsPerPack = parseUnitsPerPack(data['unitsPerPack']);
  final allowLoose = truthy(data['allowLoose']) && unitsPerPack > 1;
  Exact price, mrp;
  int gst, reorder, stock;
  try {
    price = decimalNumber(data['price']);
    mrp = decimalNumber(data['mrp']);
    gst = wholeNumber(data['gst']);
    reorder = isTruthy(data['reorder']) ? wholeNumber(data['reorder']) : 0;
    stock = isTruthy(data['stock']) ? wholeNumber(data['stock']) : 0;
  } on FormatException {
    throw const RuleError('Price, MRP, GST, reorder level and stock must be numbers.');
  }
  if (price <= Exact.zero || mrp <= Exact.zero) throw const RuleError('Price and MRP must be greater than zero.');
  if (price > mrp) throw const RuleError('Selling price cannot be higher than MRP.');
  if (!gstRates.contains(gst)) throw const RuleError('GST must be 0, 5, 12, 18 or 28 percent.');
  if (reorder < 0 || stock < 0) throw const RuleError('Reorder level and stock cannot be negative.');
  final batch = cleanText(data['batch'], 'Batch', 40);
  final expiry = cleanText(data['expiry'], 'Expiry', 10);
  if (stock != 0) {
    if (batch.isEmpty) throw const RuleError('Enter a batch number for the opening stock.');
    validateDate(expiry, 'Expiry');
    if (isExpired(expiry, on: on)) throw const RuleError('Expiry date cannot be in the past.');
  }
  final category = cleanText(data['category'], 'Category', 40);
  final schedule = validateSchedule(data['schedule']);
  final refillDays = validateRefillDays(data['refillDays']);
  return NewProduct(
      Product(name: name, brand: cleanText(data['brand'], 'Brand', 120),
          manufacturer: cleanText(data['manufacturer'], 'Manufacturer', 80),
          composition: cleanText(data['composition'], 'Composition', 200),
          category: category.isEmpty ? 'Others' : category, hsn: cleanText(data['hsn'], 'HSN', 12),
          price: price.times(100).roundHalfUp(), mrp: mrp.times(100).roundHalfUp(), gst: gst, reorder: reorder,
          emoji: '💊', tone: 'thumb-blue', unitsPerPack: unitsPerPack, allowLoose: allowLoose,
          barcode: normalizeBarcode(isTruthy(data['barcode']) ? '${data['barcode']}' : ''), schedule: schedule,
          refillDays: refillDays),
      batch: batch, expiry: expiry, stock: stock * unitsPerPack);
}

/// Stock received into a batch: quantity in packs plus loose base units. Returns (batch, total base units).
(String, int) validateReceive(Object? batch, Object? expiry, Object? quantity, List<Json> existingBatches,
    {int unitsPerPack = 1, Object? loose = 0, String? on}) {
  final name = cleanText(batch, 'Batch', 40);
  if (name.isEmpty) throw const RuleError('Enter the batch number.');
  final date = validateDate(expiry, 'Expiry');
  if (isExpired(date, on: on)) throw const RuleError('Expiry date cannot be in the past.');
  int packs, extra;
  try {
    packs = isTruthy(quantity) ? wholeNumber(quantity) : 0;
    extra = isTruthy(loose) ? wholeNumber(loose) : 0;
  } on FormatException {
    throw const RuleError('Quantity must be a whole number.');
  }
  if (packs < 0 || extra < 0) throw const RuleError('Quantity cannot be negative.');
  final total = packs * (unitsPerPack < 1 ? 1 : unitsPerPack) + extra;
  if (total < 1) throw const RuleError('Quantity must be at least 1.');
  for (final entry in existingBatches) {
    if (entry.str('batch') == name && entry.str('expiry') != expiry && entry.integer('stock') > 0) {
      throw const RuleError('That batch number already exists with a different expiry date.');
    }
  }
  return (name, total);
}

// ---- settings -------------------------------------------------------------------

LoyaltyRules validateRules(Json data) {
  int points, earn, cap;
  try {
    if (!data.containsKey('pointsPerRupee') || !data.containsKey('earnPer') ||
        !data.containsKey('redeemMaxPercent')) {
      throw const FormatException('missing');
    }
    points = wholeNumber(data['pointsPerRupee']);
    earn = wholeNumber(data['earnPer']);
    cap = wholeNumber(data['redeemMaxPercent']);
  } on FormatException {
    throw const RuleError('Reward values must be whole numbers.');
  }
  if (points < 1 || points > 10) throw const RuleError('Points per step must be between 1 and 10.');
  if (earn < 1) throw const RuleError('Spend per step must be at least ₹1.');
  if (cap < 1 || cap > 100) throw const RuleError('Maximum redemption must be between 1% and 100%.');
  return LoyaltyRules(pointsPerRupee: points, earnPer: earn, redeemMaxPercent: cap);
}

/// A bill discount: percent (basis points) or a fixed amount (paise).
class BillDiscount {
  const BillDiscount.percent(this.value) : isPercent = true;
  const BillDiscount.fixed(this.value) : isPercent = false;

  /// From a record: kind 'percent' with basis points, or 'fixed' with paise.
  factory BillDiscount.of(String kind, int value) =>
      kind == 'percent' ? BillDiscount.percent(value) : BillDiscount.fixed(value);

  /// From what was typed: a percentage, or rupees.
  factory BillDiscount.typed(String kind, Object? amount) =>
      kind == 'percent' ? BillDiscount.percent(basisPoints(amount)) : BillDiscount.fixed(paiseFromRupees(amount));

  final bool isPercent;

  /// Basis points for a percent discount, paise for a fixed one.
  final int value;

  String get kind => isPercent ? 'percent' : 'fixed';
}

class OfferInput {
  const OfferInput({required this.name, required this.discount, required this.end});

  final String name;
  final BillDiscount discount;
  final String end;

  /// [name, discount (basis points or paise), kind, end].
  List<Object?> toJson() => [name, discount.value, discount.kind, end];
}

OfferInput validateOffer(Object? name, Object? discount, Object? kind, Object? end) {
  final title = cleanText(name, 'Offer name', 60);
  if (title.isEmpty) throw const RuleError('Enter the offer name.');
  Exact amount;
  try {
    amount = decimalNumber(discount);
  } on FormatException {
    throw const RuleError('Discount must be a number.');
  }
  if (kind != 'percent' && kind != 'fixed') throw const RuleError('Offer type must be percent or fixed.');
  if (amount <= Exact.zero || (kind == 'percent' && amount > Exact.hundred) || amount > Exact.integer(100000)) {
    throw const RuleError('Enter a valid discount amount.');
  }
  final scaled = amount.times(100).roundHalfUp();
  return OfferInput(name: title, end: validateDate(end, 'End date'),
      discount: kind == 'percent' ? BillDiscount.percent(scaled) : BillDiscount.fixed(scaled));
}

StoreProfile validateStore(Json data) {
  const defaults = StoreProfile();
  final base = defaults.toJson();
  String field(String key, int limit) => cleanText(data.containsKey(key) ? data[key] : base[key], key, limit);
  final store = StoreProfile(name: field('name', 80), branch: field('branch', 40), address: field('address', 200),
      city: field('city', 60), state: field('state', 60), pincode: field('pincode', 10), phone: field('phone', 20),
      licences: validateLicences(data), pharmacistName: cleanText(data['pharmacistName'], 'Pharmacist name', 80),
      pharmacistRegNo: cleanText(data['pharmacistRegNo'], 'Pharmacist registration no.', 40),
      strictScheduleH: truthy(data['strictScheduleH']), invoicePrefix: field('invoicePrefix', 10),
      gstin: cleanText(data['gstin'], 'GSTIN', 15).toUpperCase());
  if (store.name.isEmpty || store.invoicePrefix.isEmpty) {
    throw const RuleError('Store name and invoice prefix are required.');
  }
  if (store.gstin.isNotEmpty && !gstinPattern.hasMatch(store.gstin)) {
    throw const RuleError('Enter a valid 15-character GSTIN or leave it blank.');
  }
  if (store.pincode.isNotEmpty && !RegExp(r'^\d{6}$').hasMatch(store.pincode.replaceAll(' ', ''))) {
    throw const RuleError('Enter a 6-digit PIN code or leave it blank.');
  }
  checkOptionalPhone(store.phone);
  return store;
}

BankDetails validateBank(Json data) {
  String field(String key) => cleanText(data[key], key, 80);
  final accountType = field('accountType').isEmpty ? 'Current' : field('accountType');
  final bank = BankDetails(accountHolder: field('accountHolder'), bankName: field('bankName'),
      branch: field('branch'), accountNumber: field('accountNumber').replaceAll(' ', ''),
      ifsc: field('ifsc').toUpperCase().replaceAll(' ', ''), accountType: accountType,
      upiId: field('upiId').replaceAll(' ', ''));
  if (!accountTypes.contains(bank.accountType)) throw const RuleError('Choose a valid account type.');
  if (bank.accountNumber.isNotEmpty && !RegExp(r'^\d{9,18}$').hasMatch(bank.accountNumber)) {
    throw const RuleError('Account number must be 9-18 digits.');
  }
  if (bank.ifsc.isNotEmpty && !ifscPattern.hasMatch(bank.ifsc)) {
    throw const RuleError('Enter a valid 11-character IFSC (for example HDFC0001234).');
  }
  if (bank.upiId.isNotEmpty && !RegExp(r'^[\w.\-]{2,64}@[A-Za-z][A-Za-z0-9]{1,31}$').hasMatch(bank.upiId)) {
    throw const RuleError('Enter a valid UPI ID such as store@bank.');
  }
  final anyBank = [bank.accountNumber, bank.ifsc, bank.bankName].any((v) => v.isNotEmpty);
  final allBank = [bank.accountHolder, bank.bankName, bank.accountNumber, bank.ifsc].every((v) => v.isNotEmpty);
  if (anyBank && !allBank) throw const RuleError('Enter account holder, bank, account number and IFSC together.');
  return bank;
}

const businessTypes = ['Proprietorship', 'Partnership', 'Private limited', 'LLP', 'Other'];
final panPattern = RegExp(r'^[A-Z]{5}\d{4}[A-Z]$');

/// The business behind a shop being registered (first run on the PC): who owns it and how to reach them.
/// Owner, business name, mobile and email are required, so the activation team can reply.
Map<String, String> validateBusiness(Json data) {
  String field(String key, String label, int limit) => cleanText(data[key], label, limit);
  final business = {
    'businessName': field('businessName', 'Business name', 80), 'ownerName': field('ownerName', 'Owner name', 80),
    'businessType': field('businessType', 'Business type', 40), 'phone': field('phone', 'Mobile', 20),
    'email': field('email', 'Email', 120), 'pan': field('pan', 'PAN', 10).toUpperCase().replaceAll(' ', ''),
  };
  if (business['businessName']!.isEmpty || business['ownerName']!.isEmpty) {
    throw const RuleError('Business name and owner name are required.');
  }
  if (business['businessType']!.isEmpty) business['businessType'] = businessTypes.first;
  if (!businessTypes.contains(business['businessType'])) throw const RuleError('Choose a valid business type.');
  if (business['phone']!.isEmpty || business['email']!.isEmpty) {
    throw const RuleError('Mobile and email are required, so we can send your licence key.');
  }
  checkOptionalPhone(business['phone']!);
  checkOptionalEmail(business['email']!);
  if (business['pan']!.isNotEmpty && !panPattern.hasMatch(business['pan']!)) {
    throw const RuleError('Enter a valid 10-character PAN (for example ABCDE1234F) or leave it blank.');
  }
  return business;
}

/// The store profile for registration: [validateStore], plus the address and drug licence a pharmacy must have.
StoreProfile validateRegisteredStore(Json data) {
  final store = validateStore(data);
  if ([store.address, store.city, store.state, store.pincode].any((v) => v.isEmpty)) {
    throw const RuleError('Enter the store address, city, state and PIN code.');
  }
  if (store.licences.isEmpty) throw const RuleError('Enter the drug licence number.');
  return store;
}

String validatePassword(Object? password) {
  if (password is! String || charCount(password) < 8 || charCount(password) > 128) {
    throw const RuleError('Password must be 8-128 characters.');
  }
  return password;
}

// ---- selling from batches -------------------------------------------------------------

/// Sort that keeps equal items in their original order.
List<T> _stableSorted<T>(List<T> items, int Function(T, T) compare) {
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  indexed.sort((a, b) {
    final c = compare(a.$2, b.$2);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// Earliest-expiry unexpired batch with at least [need] base units beyond what the cart holds.
Batch? availableBatch(Product product, Map<String, int> reserved, {String? on, int need = 1}) {
  for (final batch in _stableSorted(product.batches, (a, b) => a.expiry.compareTo(b.expiry))) {
    if (batch.stock - (reserved[batch.id] ?? 0) >= need && !isExpired(batch.expiry, on: on)) return batch;
  }
  return null;
}

/// Split [count] packs or loose units across unexpired batches, earliest expiry first. A pack comes whole
/// from one batch. Null when stock is short. [reserved] (base units already in the cart) is not changed.
List<(Batch, int)>? allocate(Product product, Map<String, int> reserved, String unit, int count, {String? on}) {
  final needEach = baseQty(product, unit, 1);
  var left = count;
  final plan = <(Batch, int)>[];
  final ordered = _stableSorted(product.batches, (a, b) {
    final byExpiry = a.expiry.compareTo(b.expiry);
    return byExpiry != 0 ? byExpiry : a.batch.compareTo(b.batch);
  });
  for (final batch in ordered) {
    if (left <= 0) break;
    if (isExpired(batch.expiry, on: on)) continue;
    final free = ((batch.stock - (reserved[batch.id] ?? 0)) / needEach).floor();
    final take = left < free ? left : free;
    if (take > 0) {
      plan.add((batch, take));
      left -= take;
    }
  }
  return left <= 0 ? plan : null;
}

/// Base units still sellable (unexpired, not in the cart), and the whole packs obtainable from them.
(int, int) freeUnits(Product product, Map<String, int> reserved, {String? on}) {
  var units = 0;
  var packs = 0;
  for (final batch in product.batches) {
    if (isExpired(batch.expiry, on: on)) continue;
    final free = batch.stock - (reserved[batch.id] ?? 0);
    final available = free < 0 ? 0 : free;
    units += available;
    packs += available ~/ product.packSize;
  }
  return (units, packs);
}

// ---- bill maths --------------------------------------------------------------------

/// One bill line: quantity, price per unit (paise), GST %, own discount (basis points). [details] carries
/// what the bill shows (product, batch, unit label…) through to the invoice.
class CartLine {
  const CartLine({required this.qty, required this.price, required this.gst, this.disc = 0, this.details = const {}});

  factory CartLine.fromJson(Json j) => CartLine(qty: j.integer('qty'), price: j.money('price'),
      gst: j.integer('gst'), disc: j.bp('disc'), details: Map.of(j)..removeWhere((k, _) => _own.contains(k)));

  static const _own = {'qty', 'price', 'gst', 'disc'};

  final int qty;
  final int price;
  final int gst;
  final int disc;
  final Json details;

  Exact get gross => paiseExact(price).times(qty);

  /// Amount after the line's own discount, before the bill discount and GST.
  Exact get net => gross * Exact.integer(10000 - disc).over(10000);

  Json toJson() => {...details, 'qty': qty, 'price': price, 'gst': gst, 'disc': disc};
}

class CartTotals {
  const CartTotals({required this.lineDiscount, required this.subtotal, required this.discount,
      required this.taxable, required this.tax, required this.gross, required this.maxRedeem, required this.redeem,
      required this.total});

  factory CartTotals.fromJson(Json j) => CartTotals(lineDiscount: j.money('lineDiscount'), subtotal: j.money('subtotal'),
      discount: j.money('discount'), taxable: j.money('taxable'), tax: j.money('tax'), gross: j.money('gross'),
      maxRedeem: j.integer('maxRedeem'), redeem: j.integer('redeem'), total: j.money('total'));

  /// Paise.
  final int lineDiscount;
  final int subtotal;
  final int discount;
  final int taxable;
  final int tax;
  final int gross;

  /// Points (1 point = ₹1).
  final int maxRedeem;
  final int redeem;
  final int total;

  Json toJson() => {'lineDiscount': lineDiscount, 'subtotal': subtotal, 'discount': discount,
      'taxable': taxable, 'tax': tax, 'gross': gross, 'maxRedeem': maxRedeem,
      'redeem': redeem, 'total': total};
}

/// Totals for a bill. An offer overrides a manual bill discount. Each line's own discount comes first; the
/// bill discount applies to what is left, then GST per line on its share. Points pay for at most
/// redeemMaxPercent of the bill. Every figure is exact until it is rounded to the paisa here.
CartTotals cartTotals(List<CartLine> lines, LoyaltyRules rules,
    {Customer? customer, BillDiscount? offer, BillDiscount? manual, int redeemInput = 0}) {
  final lineDiscount = lines.fold(Exact.zero, (sum, l) => sum + (l.gross - l.net));
  final subtotal = lines.fold(Exact.zero, (sum, l) => sum + l.net);
  final bill = offer ?? manual ?? const BillDiscount.fixed(0);
  final raw = bill.isPercent ? subtotal * Exact.integer(bill.value).over(10000) : paiseExact(bill.value);
  final discount = raw.max(Exact.zero).min(subtotal);
  final taxable = subtotal - discount;
  final ratio = subtotal.isZero ? Exact.zero : taxable / subtotal;
  final tax = lines.fold(Exact.zero, (sum, l) => sum + l.net * ratio * Exact.integer(l.gst).over(100));
  final gross = taxable + tax;
  final maxRedeem = customer == null
      ? 0
      : _minInt(customer.points, (gross * Exact.integer(rules.redeemMaxPercent).over(10000)).floor());
  final redeem = redeemInput.clamp(0, maxRedeem < 0 ? 0 : maxRedeem);
  final total = (gross - paiseExact(pointsToPaise(redeem))).max(Exact.zero);
  return CartTotals(lineDiscount: lineDiscount.roundHalfUp(), subtotal: subtotal.roundHalfUp(),
      discount: discount.roundHalfUp(), taxable: taxable.roundHalfUp(), tax: tax.roundHalfUp(),
      gross: gross.roundHalfUp(), maxRedeem: maxRedeem, redeem: redeem, total: total.roundHalfUp());
}

int _minInt(int a, int b) => a < b ? a : b;

/// Points earned on a bill: whole earning steps of the amount after discounts.
int pointsEarned(CartTotals totals, LoyaltyRules rules, Customer? customer) {
  if (customer == null) return 0;
  return ((totals.subtotal - totals.discount) / (rules.earnPer * 100)).floor() * rules.pointsPerRupee;
}

/// CGST + SGST when the customer is in the shop's state (or gives none); IGST otherwise.
bool isIntraState(StoreProfile store, Customer? customer) {
  final state = customer?.state ?? '';
  return state.isEmpty || state.trim().toLowerCase() == store.state.trim().toLowerCase();
}

class InvoiceLine {
  const InvoiceLine(this.line, {required this.amount, required this.taxable, required this.tax,
      required this.cgst, required this.sgst, required this.igst});

  final CartLine line;

  /// Paise: line amount after its own discount; its share of the taxable value; GST and its split.
  final int amount;
  final int taxable;
  final int tax;
  final int cgst;
  final int sgst;
  final int igst;

  Json toJson() => {...line.toJson(), 'amount': amount, 'taxable': taxable, 'tax': tax,
      'cgst': cgst, 'sgst': sgst, 'igst': igst};
}

/// GST breakup per line for the invoice, from the bill's rounded totals.
List<InvoiceLine> invoiceLines(List<CartLine> lines, CartTotals totals, {required bool intra}) {
  final ratio = totals.subtotal == 0 ? Exact.zero : paiseExact(totals.taxable) / paiseExact(totals.subtotal);
  return [
    for (final line in lines)
      () {
        final taxable = line.net * ratio;
        final tax = taxable * Exact.integer(line.gst).over(100);
        final half = tax.over(2).roundHalfUp();
        return InvoiceLine(line, amount: line.net.roundHalfUp(), taxable: taxable.roundHalfUp(),
            tax: tax.roundHalfUp(), cgst: intra ? half : 0, sgst: intra ? half : 0, igst: intra ? 0 : tax.roundHalfUp());
      }(),
  ];
}

/// A line discount (basis points) within 0-100% and the product's own limit.
int validateLineDiscount(Object? value, int? maxDiscount, String name) {
  Exact disc;
  try {
    disc = isTruthy(value) ? decimalNumber(value) : Exact.zero;
  } on FormatException {
    throw const RuleError('Line discount must be a number.');
  }
  if (disc < Exact.zero || disc > Exact.hundred) {
    throw const RuleError('Line discount must be between 0 and 100 percent.');
  }
  if (maxDiscount != null && disc.times(100) > Exact.integer(maxDiscount)) {
    throw RuleError('$name allows at most ${_g(maxDiscount)}% discount.');
  }
  return disc.times(100).roundHalfUp();
}

/// A percentage in basis points written like Python's '%g': 10, 12.5.
String _g(int basisPoints) {
  final whole = basisPoints ~/ 100;
  final fraction = basisPoints % 100;
  if (fraction == 0) return '$whole';
  return '$whole.${fraction.toString().padLeft(2, '0').replaceAll(RegExp(r'0$'), '')}';
}

/// A bill may be dated today or within the past year, never in the future.
String validateBillDate(Object? value, {String? on, int maxAgeDays = 365}) {
  final date = validateDate(value, 'Bill date');
  final base = on ?? today();
  if (date.compareTo(base) > 0) throw const RuleError('Bill date cannot be in the future.');
  if (date.compareTo(addDays(base, -maxAgeDays)) < 0) {
    throw RuleError('Bill date cannot be more than $maxAgeDays days in the past.');
  }
  return date;
}
