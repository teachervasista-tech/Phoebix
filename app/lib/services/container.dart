/// Wires the data layer into the services: the one object the app (or the hub, per device) works with.
library;

import '../data/database.dart';
import '../domain/security.dart';
import 'accounts.dart';
import 'backup.dart';
import 'billing.dart';
import 'catalog.dart';
import 'core.dart';
import 'devices.dart';
import 'licensing.dart';
import 'payments.dart';
import 'phonepe.dart';
import 'purchasing.dart';
import 'reports.dart';
import 'search.dart';
import 'shifts.dart';

class Services {
  Services(this.db, {Session? session, PaymentGateway? gateway, Map<String, (int, DateTime?)>? loginFailures,
      this.backupDir = '', this.license, this.hasher = hashPassword})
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
    credit = CreditService(db, this.session);
    purchases = PurchaseService(db, this.session);
    shifts = ShiftService(db, this.session);
    search = SearchService(db, this.session);
    payments = PaymentService(db, this.session, this.gateway);
    backup = BackupService(db, this.session, backupDir);
    reports = ReportService(db, this.session, backupWarning: backup.warning);
    devices = DeviceService(db, this.session);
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

  late final AuthService auth;
  late final UserService users;
  late final SettingsService settings;
  late final InventoryService inventory;
  late final CustomerService customers;
  late final LoyaltyService loyalty;
  late final BillingService billing;
  late final DoctorService doctors;
  late final CreditService credit;
  late final PurchaseService purchases;
  late final ShiftService shifts;
  late final SearchService search;
  late final PaymentService payments;
  late final ReportService reports;
  late final DeviceService devices;
  late final BackupService backup;

  /// Another set of services over the same database with its own signed-in user (one per paired device).
  Services forSession([Session? session]) => Services(db, session: session ?? Session(), gateway: gateway,
      loginFailures: loginFailures, backupDir: backupDir, license: license, hasher: hasher);
}
