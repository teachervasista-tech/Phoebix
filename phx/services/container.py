"""Wires the data layer into the services; the single object handed to the UI."""
from pathlib import Path

from ..data.database import Database
from .accounts import AuthService, UserService
from .backup import BackupService
from .billing import BillingService, CreditService, DoctorService
from .bootstrap import bootstrap
from .catalog import CustomerService, InventoryService, LoyaltyService, SettingsService
from .core import Session
from .payments import PaymentService
from .phonepe import PhonePeGateway
from .purchasing import PurchaseService
from .reports import ReportService
from .search import SearchService
from .shifts import ShiftService


class Services:
    def __init__(self, database, sample_path=None, gateway=None, backup_dir=None):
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

        self.session = Session()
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
        self.payments = PaymentService(self.db, self.session, gateway or PhonePeGateway())
        self.backup = BackupService(self.db, self.session, backup_dir or Path(self.db.path).parent / "backups")
        self.reports = ReportService(self.db, self.session, self.backup)
        # LicenseService when the licence is enforced (the built exe); None when running from source.
        self.license = None
