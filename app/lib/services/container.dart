/// Wires the data layer into the services: the one object the app (or the hub, per device) works with.
library;

import '../data/database.dart';
import '../domain/security.dart';
import 'accounts.dart';
import 'billing.dart';
import 'catalog.dart';
import 'core.dart';
import 'devices.dart';
import 'payments.dart';
import 'purchasing.dart';
import 'reports.dart';
import 'search.dart';
import 'shifts.dart';

class Services {
  Services(this.db, {Session? session, this.gateway = const NoGateway(), Map<String, (int, DateTime?)>? loginFailures,
      this.backupWarning, this.hasher = hashPassword})
      : session = session ?? Session(),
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
    payments = PaymentService(db, this.session, gateway);
    reports = ReportService(db, this.session, backupWarning: backupWarning);
    devices = DeviceService(db, this.session);
  }

  final Database db;
  final Session session;
  final PaymentGateway gateway;

  /// Failed sign-ins per username: shared by every session on this PC, so a lockout holds on all devices.
  final Map<String, (int, DateTime?)> loginFailures;
  final String? Function()? backupWarning;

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

  /// Another set of services over the same database with its own signed-in user (one per paired device).
  Services forSession([Session? session]) => Services(db, session: session ?? Session(), gateway: gateway,
      loginFailures: loginFailures, backupWarning: backupWarning, hasher: hasher);
}
