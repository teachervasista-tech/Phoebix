// The Phoebix video tour: drives the desktop app (and the phone look) over a demo shop and saves the frames
// for a YouTube video.
//
//   cd app
//   $env:PHOEBIX_VIDEO_OUT = "C:\some\folder"; flutter test tool/video/tour.dart
//   powershell -ExecutionPolicy Bypass -File tool\video\encode.ps1 -Frames "C:\some\folder" -Out phoebix-tour.mp4
//
// The folder gets the changed frames as PNGs, frames.txt (each PNG and how many frames it is held) and
// chapters.txt (timestamps for the YouTube description).
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/api.dart';
import 'package:phoebix/ui/app.dart';
import 'package:phoebix/ui/theme.dart';

import '../../test/support.dart';
import 'studio.dart';

const _password = 'counter-2026';

void main() {
  testWidgets('video tour', (tester) async {
    final out = Directory(Platform.environment['PHOEBIX_VIDEO_OUT'] ?? 'build/video');
    final s = Studio(tester, out);
    await tester.runAsync(loadFonts);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    debugDisableShadows = false;
    try {
      await s.start();
      final api = (await tester.runAsync(videoShop))!;
      await tester.pumpWidget(s.stage(PhoebixApp(api: api)));
      await tour(s, api);
    } finally {
      s.finish();
      debugDefaultTargetPlatformOverride = null;
      debugDisableShadows = true;
    }
  }, timeout: const Timeout(Duration(hours: 2)));
}

String _day(int daysAgo) => DateTime.now().subtract(Duration(days: daysAgo)).toIso8601String().substring(0, 10);

/// The app's API, with anything about this PC (the user's folders, its name) replaced by neutral words, so
/// no one's own paths end up in a public video (Settings suggests backup folders from the user's profile).
class _VideoApi extends LocalApi {
  _VideoApi(super.services);

  static final _home = Platform.environment['USERPROFILE'] ?? '';
  static final _user = Platform.environment['USERNAME'] ?? '';
  static final _host = Platform.localHostname;

  @override
  Future<Object?> call(String method, [Map<String, Object?> args = const {}]) async {
    final result = await super.call(method, args);
    const local = ['backup.', 'license.', 'devices.', 'hub.', 'registration.'];
    return local.any(method.startsWith) ? _clean(result) : result;
  }

  static Object? _clean(Object? value) => switch (value) {
        final String text => _neutral(text),
        final List<Object?> list => [for (final v in list) _clean(v)],
        final Map<Object?, Object?> map => <String, Object?>{for (final e in map.entries) '${e.key}': _clean(e.value)},
        _ => value,
      };

  static String _neutral(String text) {
    var out = text;
    if (_home.isNotEmpty) out = out.replaceAll(_home, r'C:\Users\Pharmacy');
    if (_host.isNotEmpty) out = out.replaceAll(_host, 'SHOP-PC');
    if (_user.length > 2) out = out.replaceAll(_user, 'Pharmacy');
    return out;
  }
}

/// The demo shop, with a week of bills for the charts, a distributor, a doctor and a running offer.
Future<LocalApi> videoShop() async {
  final services = await demoShop();
  await services.admin();
  final api = _VideoApi(services);
  final products = services.productsByName();
  Map<String, Object?> line(String name, int qty) =>
      {'productId': products[name]!['id'], 'batchId': batchesOf(products[name]!).first['id'], 'qty': qty};
  const week = [
    (6, ['Hand Sanitizer', 'Antiseptic Cream'], 'Cash'), (6, ['Digital Thermometer'], 'Cash'),
    (5, ['Calcium + D3', 'Allergy Relief 10 mg'], 'Cash'), (5, ['Hand Sanitizer'], 'Cash'),
    (5, ['Paracetamol 650 mg'], 'Cash'), (4, ['Digital Thermometer', 'Antiseptic Cream'], 'Cash'),
    (4, ['Calcium + D3'], 'Cash'), (3, ['Allergy Relief 10 mg', 'Hand Sanitizer'], 'Cash'),
    (3, ['Antiseptic Cream'], 'Cash'), (3, ['Digital Thermometer'], 'Cash'),
  ];
  for (final (ago, names, payment) in week) {
    await api.call('billing.checkout', {
      'request': {'lines': [for (final n in names) line(n, 2)], 'date': _day(ago)},
      'payment': payment,
    });
  }
  await api.call('purchases.addDistributor', {'data': {'name': 'Sri Sai Pharma Distributors', 'phone': '9848012345',
      'state': 'Telangana'}});
  await api.call('purchases.addDistributor', {'data': {'name': 'MedPlus Wholesale', 'phone': '9849098765',
      'state': 'Telangana'}});
  await api.call('doctors.add', {'data': {'name': 'Kavitha Rao', 'specialty': 'General physician',
      'phone': '9866011223', 'registration': 'TSMC 45821'}});
  await api.call('loyalty.addOffer', {'name': 'Winter wellness', 'discount': '10', 'kind': 'percent', 'end': _day(-30)});
  await services.auth.changePassword('admin123', _password);
  services.auth.logout();
  return api;
}

Future<void> tour(Studio s, LocalApi api) async {
  await s.titleCard('Phoebix', 'Pharmacy billing, stock and GST for Indian pharmacies.\nOn your Windows PC and Android phones.',
      hold: 4, chapter: 'Introduction');
  await signIn(s);
  await dashboard(s);
  await shift(s);
  await sale(s);
  await purchase(s);
  await inventory(s);
  await customers(s);
  await rewards(s);
  await reports(s);
  await search(s);
  await users(s);
  await settings(s);
  await phone(s, api);
  await s.titleCard('Phoebix', 'Billing · Stock & expiry · GST · Purchases · Credit · Rewards · Reports · Backups\n'
      'Windows PC and Android', hold: 5, chapter: 'Summary');
  await s.contactCard();
}

Finder _field(String label) => find.widgetWithText(TextField, label);

Future<void> signIn(Studio s) async {
  await s.say('Sign in', 'Everyone at the counter has their own login, and every bill records who made it.',
      chapter: true);
  await s.type(find.byKey(const Key('login-username')), 'admin');
  await s.type(find.byKey(const Key('login-password')), _password);
  await s.click(find.widgetWithText(FilledButton, 'Sign in'), after: 1);
}

Future<void> dashboard(Studio s) async {
  await s.say('Dashboard', "Today's sales, what customers owe and what you owe distributors, with the last 7 days.",
      chapter: true);
  await s.moveTo(find.text('Sales — last 7 days'), seconds: 1.2, nudge: const Offset(260, 160));
  await s.wait(2.5);
  await s.say('Alerts', 'Low stock, batches close to expiry and payments due, the moment you open Phoebix.');
  await s.moveTo(find.text('Alerts — stock, expiry and payments'), seconds: 1, nudge: const Offset(0, 120));
  await s.wait(3);
  s.snap('dashboard');
}

Future<void> shift(Studio s) async {
  await s.say('Shifts', 'Count the cash in the drawer when you start; Phoebix totals each payment mode at the end.',
      chapter: true);
  await s.click(find.widgetWithText(OutlinedButton, 'Start shift'), after: 0.6);
  await s.type(_field('Cash in drawer now (₹)'), '2000', clickFirst: false);
  s.snap('shift');
  await s.click(find.widgetWithText(FilledButton, 'Start'), after: 1.5);
}

Future<void> sale(Studio s) async {
  await s.say('New Sale', 'Scan a barcode or type a few letters of the name, salt or maker. Enter adds it to the bill.',
      chapter: true);
  await s.click(find.text('New Sale').first, after: 0.5);
  await s.type(find.byKey(const Key('pos-search')), 'para');
  await s.wait(0.6);
  await s.enter(after: 0.8);
  await s.say('Strips or loose tablets', 'Sell whole strips or single tablets; the earliest-expiring batch goes first.');
  await s.wait(1.5);
  s.snap('qty');
  await s.click(find.widgetWithText(ActionChip, '2 strips'), after: 0.8);
  await s.type(find.byKey(const Key('pos-search')), 'cough');
  await s.enter(after: 0.8);
  await s.say('The bill', 'Change the quantity, batch or discount of any line. Alt+F hides the summary for more lines.');
  await s.click(find.textContaining('Hide summary'), after: 2.5);
  await s.click(find.textContaining('Show summary'), after: 0.6);
  await s.say('Patient, doctor and offers', 'Pick the customer to earn and redeem points, and the doctor for the record.');
  await s.type(_field('Patient / customer'), 'Priya');
  await s.enter(after: 0.6);
  await s.type(_field('Doctor'), 'Kavitha');
  await s.enter(after: 0.6);
  await s.click(find.text('No offer'), after: 0.6);
  await s.click(find.textContaining('Winter wellness').last, after: 0.8);
  await s.type(_field('Redeem points'), '20');
  await s.wait(0.8);
  s.snap('bill');
  await s.say('GST worked out for you', 'Item GST, discounts and points are added up as you go. Cash, UPI, card or credit.');
  await s.moveTo(find.byKey(const Key('pos-total')), seconds: 0.8);
  await s.wait(2);
  await s.click(find.byKey(const Key('pos-checkout')), after: 1.2);
  await s.say('Invoice', 'A GST invoice to print on A4 or an 80 mm receipt printer. The stock is updated at once.');
  await s.wait(3.5);
  s.snap('invoice');
  await s.click(find.widgetWithText(TextButton, 'Close'), after: 0.8);
}

Future<void> purchase(Studio s) async {
  await s.say('Purchases', "Enter a distributor's bill line by line, or import their Excel or CSV file in one go.",
      chapter: true);
  await s.click(find.text('Purchases').first, after: 0.5);
  await s.type(_field('Distributor *'), 'Sri Sai');
  await s.enter(after: 0.5);
  await s.type(_field('Invoice no. *'), 'SSP-2291');
  await s.type(_field('Product *'), 'Vitamin C');
  await s.enter(after: 0.5);
  await s.type(_field('Batch *'), 'VTC25A01');
  await s.type(_field('Expiry *'), _day(-540));
  await s.type(_field('Qty (packs) *'), '30');
  await s.type(_field('Rate/pack ₹ *'), '52', after: 0.2);
  s.snap('purchase-line');
  await s.click(find.textContaining('Add line'), after: 1);
  await s.say('Stock, rates and dues', 'Saving adds the batch to stock and the bill to what you owe the distributor.');
  await s.wait(1.5);
  s.snap('purchase');
  await s.click(find.textContaining('Save purchase'), after: 1.5);
  await s.click(find.text('Distributors & dues'), after: 2.5);
  s.snap('dues');
}

Future<void> inventory(Studio s) async {
  await s.say('Inventory', 'Every batch with its expiry, stock and reorder level. Low stock and near-expiry are marked.',
      chapter: true);
  await s.click(find.text('Inventory').first, after: 0.6);
  await s.wait(2.5);
  await s.type(find.widgetWithText(TextField, 'Search products'), 'vitamin');
  await s.wait(0.8);
  await s.click(find.text('Vitamin C 500 mg').last, after: 0.5);
  await s.click(find.widgetWithText(OutlinedButton, 'Medicine info'), after: 1);
  await s.say('Medicine info', 'Composition, every batch, purchase history and margin, with substitutes one key away.');
  await s.wait(3);
  s.snap('medicine');
  await s.key(LogicalKeyboardKey.escape, after: 0.6);
  await s.say('Barcodes and labels', 'Scan packs with a USB scanner or the phone camera, and print barcode labels.');
  await s.wait(2.5);
}

Future<void> customers(Studio s) async {
  await s.say('Customers', 'Purchase history, loyalty tier and points for each customer.', chapter: true);
  await s.click(find.text('Customers').first, after: 0.6);
  await s.wait(1.5);
  await s.moveTo(find.text('Priya Reddy').last);
  await s.tester.tap(Studio.inApp(find.text('Priya Reddy')).last);
  await s.tester.pump(const Duration(milliseconds: 60));
  await s.tester.tap(Studio.inApp(find.text('Priya Reddy')).last);
  await s.wait(1.2);
  await s.say('Repeat a bill', 'Open a customer to see every bill, and bill the same medicines again in one click.');
  await s.wait(3);
  s.snap('customer');
  await s.key(LogicalKeyboardKey.escape, after: 0.6);
  await s.click(find.text('Credit dues'), after: 0.6);
  await s.say('Credit dues', 'Who owes what and since when. Record payments as they come in.');
  await s.wait(2.5);
  await s.click(find.text('Doctors'), after: 0.6);
  await s.say('Doctors', 'Prescribing doctors, with the bills and value each one brings.');
  await s.wait(2.5);
}

Future<void> rewards(Studio s) async {
  await s.say('Rewards & Offers', 'Set how customers earn points, and how much of a bill they can pay with them.',
      chapter: true);
  await s.click(find.text('Rewards & Offers').first, after: 0.6);
  await s.moveTo(find.text('Earning & redemption'), seconds: 0.8, nudge: const Offset(0, 120));
  await s.wait(3.5);
  await s.say('Offers', 'Run a discount offer until an end date; the counter picks it from a list on the bill.');
  await s.moveTo(find.textContaining('Winter wellness'), seconds: 0.8);
  await s.wait(4);
}

Future<void> reports(Studio s) async {
  await s.say('Reports', 'Sales, returns, stock, GST, payments and shifts, for any range of dates. Export to CSV.',
      chapter: true);
  await s.click(find.text('Reports').first, after: 0.6);
  await s.wait(2.5);
  await s.click(find.text('Sales bills'), after: 2);
  await s.click(find.text('GST'), after: 0.6);
  await s.say('GST', 'GST on sales and on purchases by rate, and the net payable: a summary for your GST return.');
  await s.wait(3);
  s.snap('gst');
  await s.click(find.text('Stock'), after: 2.5);
}

Future<void> search(Studio s) async {
  await s.say('Search everything', 'Ctrl+Space finds any product, customer, bill or distributor from anywhere.',
      chapter: true);
  await s.click(find.text('Search').first, after: 0.6);
  await s.type(find.byType(TextField).last, 'priya', clickFirst: false);
  await s.wait(3);
  s.snap('search');
  await s.type(find.byType(TextField).last, 'calcium', clickFirst: false);
  await s.wait(3.5);
  await s.key(LogicalKeyboardKey.escape, after: 0.6);
}

Future<void> users(Studio s) async {
  await s.say('Users', 'Administrators and staff. Staff cannot see settings, rewards or user accounts.', chapter: true);
  await s.click(find.text('Users').first, after: 0.6);
  await s.wait(3);
  await s.click(find.text('New user'), after: 0.8);
  await s.say('New staff login', 'Give each person a login ID; they choose their own password the first time they sign in.');
  await s.wait(3.5);
  s.snap('new-user');
  await s.key(LogicalKeyboardKey.escape, after: 0.6);
}

Future<void> settings(Studio s) async {
  await s.say('Settings', 'Store details and GSTIN for the invoice, and your bank or UPI details for "Pay to".',
      chapter: true);
  await s.click(find.text('Settings').first, after: 0.6);
  await s.wait(2.5);
  await s.moveTo(const Offset(1000, 450));
  await s.say('Backups', 'A copy of everything every day and when Phoebix closes, to a cloud folder if you like.');
  await s.scroll(560, seconds: 1.2);
  await s.wait(2.5);
  s.snap('settings-1');
  await s.say('PhonePe, phones and tablets', 'Take UPI and card payments through PhonePe, and let phones work on this PC.');
  await s.scroll(800, seconds: 1.2);
  await s.wait(3);
  s.snap('settings-2');
}

Future<void> phone(Studio s, LocalApi api) async {
  await s.titleCard('On Android too', 'Phones and tablets pair with the shop PC over Wi-Fi\nand bill on the same data.',
      hold: 3, chapter: 'Android phones and tablets');
  await s.tester.pumpWidget(s.stage(_PhoneShowcase(api)));
  await s.wait(0.5);
  await s.say('Android', 'The same Phoebix on a phone: bill from the floor, check stock, look up a customer.');
  await s.type(find.byKey(const Key('login-username')), 'admin');
  await s.type(find.byKey(const Key('login-password')), _password);
  await s.click(find.widgetWithText(FilledButton, 'Sign in'), after: 1.2);
  s.snap('phone-home');
  await s.click(find.byTooltip('Open navigation menu'), after: 0.6);
  await s.click(find.text('New Sale').last, after: 1);
  await s.click(find.text('Calcium + D3'), after: 0.8);
  s.snap('phone-add');
  if (find.text('Add Calcium + D3').evaluate().isNotEmpty) {
    await s.click(find.widgetWithText(ActionChip, '1 strip'), after: 0.8);
  }
  await s.click(find.text('Antiseptic Cream'), after: 0.8);
  await s.click(find.textContaining('Bill ·').last, after: 1.2);
  await s.wait(1.5);
  s.snap('phone-bill');
  await s.moveTo(find.text('2 items in bill'), seconds: 0.5);
  await s.scroll(600, seconds: 1);
  await s.click(find.byKey(const Key('pos-checkout')), after: 2.5);
  s.snap('phone-invoice');
  await s.click(find.widgetWithText(TextButton, 'Close'), after: 1);
}

/// The phone look of the app, in a phone outline beside a line about it.
class _PhoneShowcase extends StatelessWidget {
  const _PhoneShowcase(this.api);

  final LocalApi api;

  static const _screen = Size(390, 844);

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFEEF3F1),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const SizedBox(
            width: 430,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Phoebix for Android', style: TextStyle(fontFamily: 'Segoe UI', fontSize: 34,
                  fontWeight: FontWeight.w700, color: Palette.ink)),
              SizedBox(height: 14),
              Text('Pair with the shop PC once by scanning a QR code. Bills, stock and customers stay in one place '
                  'on the PC, and every phone works on them live.',
                  style: TextStyle(fontFamily: 'Segoe UI', fontSize: 18, height: 1.5, color: Palette.muted)),
            ]),
          ),
          const SizedBox(width: 90),
          SizedBox(
            width: _screen.width * 0.86 + 24,
            height: _screen.height * 0.86 + 24,
            child: DecoratedBox(
              decoration: BoxDecoration(color: const Color(0xFF1B1F23), borderRadius: BorderRadius.circular(44),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 30, offset: Offset(0, 14))]),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(34),
                  child: FittedBox(
                    child: SizedBox.fromSize(
                      size: _screen,
                      child: MediaQuery(
                        data: MediaQuery.of(context).copyWith(size: _screen, padding: EdgeInsets.zero,
                            viewPadding: EdgeInsets.zero),
                        child: PhoebixApp(api: api, compact: true),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      );
}
