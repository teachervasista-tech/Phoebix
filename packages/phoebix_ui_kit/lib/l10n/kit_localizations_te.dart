// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'kit_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class KitLTe extends KitL {
  KitLTe([String locale = 'te']) : super(locale);

  @override
  String get weekdays => 'సోమ,మంగళ,బుధ,గురు,శుక్ర,శని,ఆది';

  @override
  String get noSalesYet => 'ఇంకా అమ్మకాలు లేవు.';

  @override
  String get nothingToShow => 'చూపించడానికి ఏమీ లేదు.';

  @override
  String get from => 'నుండి';

  @override
  String get to => 'వరకు';

  @override
  String get today => 'ఈరోజు';

  @override
  String get sevenDays => '7 రోజులు';

  @override
  String get thirtyDays => '30 రోజులు';

  @override
  String get thisYear => 'ఈ సంవత్సరం';

  @override
  String get all => 'అన్నీ';

  @override
  String get yes => 'అవును';

  @override
  String saveFile(Object fileName) {
    return '$fileName సేవ్ చేయండి';
  }

  @override
  String couldNotSaveTheFile(Object error) {
    return 'ఫైల్ సేవ్ చేయలేకపోయాం: $error';
  }

  @override
  String savedFile(Object file) {
    return '$file సేవ్ అయింది';
  }

  @override
  String get pickADate => 'తేదీ ఎంచుకోండి';

  @override
  String showList(Object name) {
    return '$name జాబితా చూపించండి';
  }

  @override
  String get hideList => 'జాబితా దాచండి';
}
