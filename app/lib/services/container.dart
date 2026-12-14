/// Wires the data layer into the services: the one object the app (or the hub, per device) works with.
library;

import 'dart:async';

import '../data/database.dart';
import 'package:phoebix_core/security.dart';
import 'accounts.dart';
import 'backup.dart';
import 'billing.dart';
import 'catalog.dart';
import 'core.dart';
import 'devices.dart';
import 'hq.dart';
import 'licensing.dart';
import 'payments.dart';
import 'phonepe.dart';
import 'purchasing.dart';
import 'refills.dart';
import 'registration.dart';
import 'registration_config.dart';
import 'reports.dart';
import 'search.dart';
import 'shifts.dart';
import 'transfers.dart';

class Services {
  Services(this.db, {Session? session, PaymentGateway? gateway, Map<String, (int, DateTime?)>? loginFailures,
      this.backupDir = '', this.license, this.hasher = hashPassword, this.relay,
      this.relayUrl = activationRelayUrl, this.hqTransport, this.appVersion = ''})
      : session = session ?? Session(),
        gateway = gateway ?? PhonePeGateway.forDatabase(db),
        loginFailures = loginFailures ?? {} {
    auth = AuthService(db, this.session, failures: this.loginFailures, hasher: hasher);
    users = UserService(db, this.session, hasher: hasher);
    settings = SettingsService(db, this.session);
    inventory = InventoryService(db, this.session);
    customers = CustomerService(db, this.session);
    loyalty = LoyaltyService(db, this.session);
    billing = BillingService(db, this.session);
    doctors = DoctorService(db, this.session);
    refills = RefillService(db, this.session);
    credit = CreditService(db, this.session);
    purchases = PurchaseService(db, this.session);
    shifts = ShiftService(db, this.session);
    search = SearchService(db, this.session);
    payments = PaymentService(db, this.session, this.gateway);
    backup = BackupService(db, this.session, backupDir);
    reports = ReportService(db, this.session, backupWarning: backup.warning);
    devices = DeviceService(db, this.session);
    registration = RegistrationService(db, license: license, transport: relay, relayUrl: relayUrl);
    hq = HqService(db, this.session, license: license, transport: hqTransport, appVersion: appVersion);
    transfers = TransferService(db, this.session, changed: () => unawaited(hq.pushPending()));
  }

  final Database db;
  final Session session;
  final PaymentGateway gateway;

  /// Failed sign-ins per username: shared by every session on this PC, so a lockout holds on all devices.
  final Map<String, (int, DateTime?)> loginFailures;

  /// Where backups go unless Settings names another folder (empty: this database has no backups, as in tests).
  final String backupDir;

  /// This PC's licence; null where none is needed (development builds, tests). Phones never have one.
  final LicenseService? license;

  /// How new passwords are hashed (tests use fewer rounds).
  final PasswordHasher hasher;

  /// Sends the registration email to [relayUrl] (tests use a fake); null: the Apps Script web app over HTTPS.
  final RelayTransport? relay;
  final String relayUrl;

  /// Sends to the head office (tests use the server in memory); null: HTTPS.
  final HqTransport? hqTransport;

  /// This Phoebix's version, told to the head office.
  final String appVersion;

  late final AuthService auth;
  late final UserService users;
  late final SettingsService settings;
  late final InventoryService inventory;
  late final CustomerService customers;
  late final LoyaltyService loyalty;
  late final BillingService billing;
  late final DoctorService doctors;
  late final RefillService refills;
  late final CreditService credit;
  late final PurchaseService purchases;
  late final ShiftService shifts;
  late final SearchService search;
  late final PaymentService payments;
  late final ReportService reports;
  late final DeviceService devices;
  late final BackupService backup;
  late final RegistrationService registration;
  late final HqService hq;
  late final TransferService transfers;

  /// Another set of services over the same database with its own signed-in user (one per paired device).
  Services forSession([Session? session]) => Services(db, session: session ?? Session(), gateway: gateway,
      loginFailures: loginFailures, backupDir: backupDir, license: license, hasher: hasher, relay: relay, relayUrl: relayUrl,
      hqTransport: hqTransport, appVersion: appVersion);
}
