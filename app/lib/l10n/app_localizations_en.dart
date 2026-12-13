// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get languageName => 'English';

  @override
  String get switchLanguage => 'తెలుగు';

  @override
  String get signOut => 'Sign out';

  @override
  String get startShift => 'Start shift';

  @override
  String get endShift => 'End shift';

  @override
  String get noShiftOpen => 'No shift open';

  @override
  String shiftOpenSince(String time, String cash) {
    return 'Shift open since $time\nopening cash $cash';
  }

  @override
  String get disconnectFromPc => 'Disconnect from PC';

  @override
  String get savingBackupBeforeClosing => 'Saving a backup before closing…';
}
