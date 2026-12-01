"""Wires the data layer into the services; the single object handed to the UI."""
from pathlib import Path

from ..data.database import Database
from .accounts import AuthService, UserService
from .backup import BackupService
from .billing import BillingService, CreditService, DoctorService
from .bootstrap import bootstrap
from .catalog import CustomerService, InventoryService, LoyaltyService, SettingsService
from .core import Session
from .devices import DeviceService
from .payments import PaymentService
from .phonepe import PhonePeGateway
from .purchasing import PurchaseService
from .reports import ReportService
from .search import SearchService
from .shifts import ShiftService


class Services:
    def __init__(self, database, sample_path=None, gateway=None, backup_dir=None, session=None):
        # Accept either a Database object (already initialized) or a path string
        if isinstance(database, Database):
            self.db = database
            if sample_path:
                bootstrap(self.db, sample_path)
        else:
            # Legacy path-based initialization
            self.db = Database(database)
            if sample_path:
                bootstrap(self.db, sample_path)

        self.gateway = gateway or PhonePeGateway()
        self.backup_dir = backup_dir or Path(self.db.path).parent / "backups"
        self.session = session or Session()
        self.auth = AuthService(self.db, self.session)
        self.users = UserService(self.db, self.session)
        self.settings = SettingsService(self.db, self.session)
        self.inventory = InventoryService(self.db, self.session)
        self.customers = CustomerService(self.db, self.session)
        self.loyalty = LoyaltyService(self.db, self.session)
        self.billing = BillingService(self.db, self.session)
        self.doctors = DoctorService(self.db, self.session)
        self.credit = CreditService(self.db, self.session)
        self.purchases = PurchaseService(self.db, self.session)
        self.shifts = ShiftService(self.db, self.session)
        self.search = SearchService(self.db, self.session)
        self.payments = PaymentService(self.db, self.session, self.gateway)
        self.backup = BackupService(self.db, self.session, self.backup_dir)
        self.reports = ReportService(self.db, self.session, self.backup)
        self.devices = DeviceService(self.db, self.session)
        # LicenseService when the licence is enforced (the built exe); None when running from source.
        self.license = None
        # The LAN hub for mobile devices (phx.hub.HubController) once the desktop app starts it; None otherwise.
        self.hub = None

    def for_session(self, session=None):
        """Another facade over the same database with its own signed-in user (one per paired mobile device).

        The service objects hold no state besides the session, so building them again is cheap."""
        other = Services(self.db, gateway=self.gateway, backup_dir=self.backup_dir, session=session or Session())
        other.license = self.license
        # Shared, not per device: the sign-in lockout counter and the lock that keeps two backups from overlapping.
        other.auth._failures = self.auth._failures
        other.backup._lock = self.backup._lock
        return other
