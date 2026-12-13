// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class LTe extends L {
  LTe([String locale = 'te']) : super(locale);

  @override
  String get languageName => 'తెలుగు';

  @override
  String get switchLanguage => 'English';

  @override
  String get signOut => 'సైన్ అవుట్';

  @override
  String get startShift => 'షిఫ్ట్ ప్రారంభించండి';

  @override
  String get endShift => 'షిఫ్ట్ ముగించండి';

  @override
  String get noShiftOpen => 'షిఫ్ట్ తెరవలేదు';

  @override
  String shiftOpenSince(String time, String cash) {
    return '$time నుండి షిఫ్ట్ తెరిచి ఉంది\nప్రారంభ నగదు $cash';
  }

  @override
  String get disconnectFromPc => 'PC నుండి డిస్‌కనెక్ట్ చేయండి';

  @override
  String get savingBackupBeforeClosing => 'మూసే ముందు బ్యాకప్ సేవ్ అవుతోంది…';
}
