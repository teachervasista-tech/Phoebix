// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'kit_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class KitLEn extends KitL {
  KitLEn([String locale = 'en']) : super(locale);

  @override
  String get weekdays => 'Mon,Tue,Wed,Thu,Fri,Sat,Sun';

  @override
  String get noSalesYet => 'No sales yet.';

  @override
  String get nothingToShow => 'Nothing to show.';

  @override
  String get from => 'From';

  @override
  String get to => 'To';

  @override
  String get today => 'Today';

  @override
  String get sevenDays => '7 days';

  @override
  String get thirtyDays => '30 days';

  @override
  String get thisYear => 'This year';

  @override
  String get all => 'All';

  @override
  String get yes => 'Yes';

  @override
  String saveFile(Object fileName) {
    return 'Save $fileName';
  }

  @override
  String couldNotSaveTheFile(Object error) {
    return 'Could not save the file: $error';
  }

  @override
  String savedFile(Object file) {
    return 'Saved $file';
  }

  @override
  String get pickADate => 'Pick a date';

  @override
  String showList(Object name) {
    return 'Show $name list';
  }

  @override
  String get hideList => 'Hide list';
}
