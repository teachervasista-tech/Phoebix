/// The shop's records as the rules see them. Money fields are whole paise; percentages are basis points.
/// JSON keys match the Python app's dicts, so fixtures, the hub and exports line up.
library;

import 'json.dart';

class Batch {
  const Batch({required this.id, required this.batch, required this.expiry, required this.stock,
      this.purchaseRate = 0, this.distributorId});

  factory Batch.fromJson(Json j) => Batch(id: j.str('id'), batch: j.str('batch'), expiry: j.str('expiry'),
      stock: j.integer('stock'), purchaseRate: j.money('purchaseRate'), distributorId: j.strOrNull('distributorId'));

  final String id;
  final String batch;
  final String expiry;

  /// Base units (tablets for strip medicines).
  final int stock;

  /// Purchase rate per pack, paise.
  final int purchaseRate;
  final String? distributorId;

  Json toJson() => {'id': id, 'batch': batch, 'expiry': expiry, 'stock': stock,
      'purchaseRate': purchaseRate, 'distributorId': distributorId};
}

class Product {
  const Product({this.id = '', this.name = '', this.brand = '', this.manufacturer = '', this.composition = '',
      this.category = 'Others', this.hsn = '', this.price = 0, this.mrp = 0, this.gst = 0, this.reorder = 0,
      this.emoji = '', this.tone = '', this.unitsPerPack = 1, this.allowLoose = false, this.barcode = '',
      this.minStock = 0, this.maxStock = 0, this.maxDiscount = 10000, this.schedule = '', this.refillDays = 0,
      this.batches = const []});

  factory Product.fromJson(Json j) => Product(id: j.str('id'), name: j.str('name'), brand: j.str('brand'),
      manufacturer: j.str('manufacturer'), composition: j.str('composition'),
      category: j.str('category', 'Others'), hsn: j.str('hsn'), price: j.money('price'), mrp: j.money('mrp'),
      gst: j.integer('gst'), reorder: j.integer('reorder'), emoji: j.str('emoji'), tone: j.str('tone'),
      unitsPerPack: j.integer('unitsPerPack', 1), allowLoose: j.flag('allowLoose'), barcode: j.str('barcode'),
      minStock: j.integer('minStock'), maxStock: j.integer('maxStock'), maxDiscount: j.bp('maxDiscount', 10000),
      schedule: j.str('schedule'), refillDays: j.integer('refillDays'), batches: [for (final b in j.objects('batches')) Batch.fromJson(b)]);

  final String id;
  final String name;
  final String brand;
  final String manufacturer;
  final String composition;
  final String category;
  final String hsn;

  /// Selling price and MRP per pack, paise.
  final int price;
  final int mrp;
  final int gst;

  /// Reorder level, min and max stock: in packs.
  final int reorder;
  final String emoji;
  final String tone;
  final int unitsPerPack;
  final bool allowLoose;
  final String barcode;
  final int minStock;
  final int maxStock;

  /// Highest line discount allowed at the counter, basis points.
  final int maxDiscount;

  /// The Drugs Rules schedule it is sold under: '' (none), 'G', 'H', 'H1' or 'X' (see compliance.dart).
  final String schedule;

  /// How many days one pack lasts a regular patient, for refill reminders; 0 when it is not taken regularly.
  final int refillDays;

  /// Batches, earliest expiry first.
  final List<Batch> batches;

  int get packSize => unitsPerPack < 1 ? 1 : unitsPerPack;
  int get stock => batches.fold(0, (sum, b) => sum + b.stock);

  Json toJson() => {'id': id, 'name': name, 'brand': brand, 'manufacturer': manufacturer,
      'composition': composition, 'category': category, 'hsn': hsn, 'price': price, 'mrp': mrp,
      'gst': gst, 'reorder': reorder, 'emoji': emoji, 'tone': tone, 'unitsPerPack': unitsPerPack,
      'allowLoose': allowLoose, 'barcode': barcode, 'minStock': minStock, 'maxStock': maxStock,
      'maxDiscount': maxDiscount, 'schedule': schedule, 'refillDays': refillDays, 'batches': [for (final b in batches) b.toJson()], 'stock': stock,
      'batch': batches.isEmpty ? '' : batches.first.batch, 'expiry': batches.isEmpty ? '' : batches.first.expiry};
}

class Customer {
  const Customer({this.id = '', this.name = '', this.phone = '', this.email = '—', this.address = '',
      this.state = '', this.gstin = '', this.drugLicense = '', this.points = 0, this.tier = 'Member',
      this.spent = 0, this.visits = 0, this.joined = '', this.initials = '', this.whatsappOptIn = false,
      this.language = 'en'});

  factory Customer.fromJson(Json j) => Customer(id: j.str('id'), name: j.str('name'), phone: j.str('phone'),
      email: j.str('email', '—'), address: j.str('address'), state: j.str('state'), gstin: j.str('gstin'),
      drugLicense: j.str('drugLicense'), points: j.integer('points'), tier: j.str('tier', 'Member'),
      spent: j.money('spent'), visits: j.integer('visits'), joined: j.str('joined'), initials: j.str('initials'),
      whatsappOptIn: j.flag('whatsappOptIn'), language: j.str('language', 'en'));

  final String id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String state;
  final String gstin;
  final String drugLicense;
  final int points;
  final String tier;

  /// Lifetime spend, paise.
  final int spent;
  final int visits;
  final String joined;
  final String initials;

  /// The customer agreed to refill reminders on WhatsApp, in [language] ('en' or 'te').
  final bool whatsappOptIn;
  final String language;

  Json toJson() => {'id': id, 'name': name, 'phone': phone, 'email': email, 'address': address, 'state': state,
      'gstin': gstin, 'drugLicense': drugLicense, 'points': points, 'tier': tier, 'spent': spent,
      'visits': visits, 'joined': joined, 'initials': initials, 'whatsappOptIn': whatsappOptIn, 'language': language};
}

class LoyaltyRules {
  const LoyaltyRules({this.earnPer = 100, this.pointsPerRupee = 1, this.redeemMaxPercent = 20,
      this.birthday = true, this.wellness = true, this.refill = false});

  factory LoyaltyRules.fromJson(Json j) => LoyaltyRules(earnPer: j.integer('earnPer', 100),
      pointsPerRupee: j.integer('pointsPerRupee', 1), redeemMaxPercent: j.integer('redeemMaxPercent', 20),
      birthday: j.flag('birthday', true), wellness: j.flag('wellness', true), refill: j.flag('refill'));

  /// Rupees of spend per earning step, and points earned per step.
  final int earnPer;
  final int pointsPerRupee;

  /// At most this percent of a bill may be paid with points.
  final int redeemMaxPercent;
  final bool birthday;
  final bool wellness;
  final bool refill;

  Json toJson() => {'earnPer': earnPer, 'pointsPerRupee': pointsPerRupee, 'redeemMaxPercent': redeemMaxPercent,
      'birthday': birthday, 'wellness': wellness, 'refill': refill};
}

/// One of the shop's drug licences: its form under the Drugs Rules (20, 21, 20F…), number and last valid day.
class DrugLicence {
  const DrugLicence({required this.form, required this.number, this.validUpto = ''});

  factory DrugLicence.fromJson(Json j) =>
      DrugLicence(form: j.str('form'), number: j.str('number'), validUpto: j.str('validUpto'));

  final String form;
  final String number;

  /// 'YYYY-MM-DD', or '' when not entered yet.
  final String validUpto;

  Json toJson() => {'form': form, 'number': number, 'validUpto': validUpto};
}

class StoreProfile {
  const StoreProfile({this.name = 'Phoebix Pharmacy', this.branch = 'Store 01', this.address = '', this.city = '',
      this.state = '', this.pincode = '', this.phone = '', this.gstin = '', this.licences = const [],
      this.pharmacistName = '', this.pharmacistRegNo = '', this.strictScheduleH = false, this.invoicePrefix = 'INV'});

  /// A profile saved before licences were kept by form holds one number, 'drugLicense': it becomes a Form 20.
  factory StoreProfile.fromJson(Json j) {
    var licences = [for (final l in j.objects('licences')) DrugLicence.fromJson(l)];
    if (licences.isEmpty && j.str('drugLicense').isNotEmpty) licences = [DrugLicence(form: '20', number: j.str('drugLicense'))];
    return StoreProfile(name: j.str('name', 'Phoebix Pharmacy'),
        branch: j.str('branch', 'Store 01'), address: j.str('address'), city: j.str('city'), state: j.str('state'),
        pincode: j.str('pincode'), phone: j.str('phone'), gstin: j.str('gstin'), licences: licences,
        pharmacistName: j.str('pharmacistName'), pharmacistRegNo: j.str('pharmacistRegNo'),
        strictScheduleH: j.flag('strictScheduleH'), invoicePrefix: j.str('invoicePrefix', 'INV'));
  }

  final String name;
  final String branch;
  final String address;
  final String city;
  final String state;
  final String pincode;
  final String phone;
  final String gstin;
  final List<DrugLicence> licences;

  /// The registered pharmacist in charge, and their State Pharmacy Council registration.
  final String pharmacistName;
  final String pharmacistRegNo;

  /// Refuse a Schedule H sale with neither a doctor nor a prescription (otherwise the counter is warned).
  final bool strictScheduleH;
  final String invoicePrefix;

  /// The licence numbers as one line ('20: TS/HYD/2024/1234, 21: …'), and as the single number older screens,
  /// bills and the registration email show.
  String get drugLicense => licences.length == 1
      ? licences.first.number
      : [for (final l in licences) '${l.form}: ${l.number}'].join(', ');

  Json toJson() => {'name': name, 'branch': branch, 'address': address, 'city': city, 'state': state,
      'pincode': pincode, 'phone': phone, 'gstin': gstin, 'drugLicense': drugLicense,
      'licences': [for (final l in licences) l.toJson()], 'pharmacistName': pharmacistName,
      'pharmacistRegNo': pharmacistRegNo, 'strictScheduleH': strictScheduleH, 'invoicePrefix': invoicePrefix};
}

class BankDetails {
  const BankDetails({this.accountHolder = '', this.bankName = '', this.branch = '', this.accountNumber = '',
      this.ifsc = '', this.accountType = 'Current', this.upiId = ''});

  factory BankDetails.fromJson(Json j) => BankDetails(accountHolder: j.str('accountHolder'),
      bankName: j.str('bankName'), branch: j.str('branch'), accountNumber: j.str('accountNumber'),
      ifsc: j.str('ifsc'), accountType: j.str('accountType', 'Current'), upiId: j.str('upiId'));

  final String accountHolder;
  final String bankName;
  final String branch;
  final String accountNumber;
  final String ifsc;
  final String accountType;
  final String upiId;

  bool get canReceive => accountNumber.isNotEmpty || upiId.isNotEmpty;

  Json toJson() => {'accountHolder': accountHolder, 'bankName': bankName, 'branch': branch,
      'accountNumber': accountNumber, 'ifsc': ifsc, 'accountType': accountType, 'upiId': upiId};
}
