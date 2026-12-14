// The screens' words: every English word has its Telugu, and the shell switches language.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/l10n/errors_te.dart';
import 'package:phoebix/ui/app.dart';
import 'package:phoebix/ui/state.dart' show pages;
import 'package:phoebix/ui/words.dart';
import 'package:phoebix_ui_kit/messages.dart' show sharedErrorsTe;

import 'ui_support.dart';

Map<String, Object?> _arb(String name) =>
    (jsonDecode(File('lib/l10n/$name').readAsStringSync()) as Map).cast<String, Object?>();

Set<String> _words(Map<String, Object?> arb) => {for (final key in arb.keys) if (!key.startsWith('@')) key};

final _placeholder = RegExp(r'\{(\w+)\}');

/// Each English message of [table] is still in the Dart files under [dirs] (its fixed words, word for word), and
/// its Telugu uses no part the English does not have.
void _stillMade(Map<String, String> table, List<String> dirs) {
  final sources = [
    for (final dir in dirs)
      for (final file in Directory(dir).listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart')) file.readAsStringSync(),
  ].join('\n')
      // 'a ' 'b' across lines is one string; \' is a quote and \\ a backslash
      .replaceAll(RegExp(r"""['"]\s*\n\s*['"]"""), '').replaceAll(r"\'", "'").replaceAll(r'\\', r'\');
  final hole = RegExp(r'\{\d+\}');
  for (final MapEntry(key: en, value: te) in table.entries) {
    for (final piece in en.split(hole).where((p) => p.trim().length > 3)) {
      expect(sources.contains(piece), isTrue, reason: 'no longer in the sources: "$piece" of "$en"');
    }
    final enHoles = {for (final m in hole.allMatches(en)) m[0]};
    expect({for (final m in hole.allMatches(te)) m[0]}.difference(enHoles), isEmpty, reason: te);
  }
}

void main() {
  everyPageInTelugu();

  test('every English word has a Telugu one, with the same placeholders', () {
    final en = _arb('app_en.arb');
    final te = _arb('app_te.arb');
    expect(_words(te).difference(_words(en)), isEmpty, reason: 'Telugu words with no English');
    expect(_words(en).difference(_words(te)), isEmpty, reason: 'English words not yet in Telugu');
    for (final key in _words(en)) {
      Set<String> holes(Object? text) => {for (final m in _placeholder.allMatches('$text')) m.group(1)!};
      expect(holes(te[key]), holes(en[key]), reason: key);
    }
  });

  test("every error message in Telugu is still made, word for word, by the shop app's services", () {
    _stillMade(teluguErrors, ['lib/services', 'lib/api', 'lib/data']);
  });

  test('every shared error message in Telugu is still made by the rules, head office or sync protocol', () {
    _stillMade(sharedErrorsTe,
        ['../packages/phoebix_core/lib', '../server/lib', '../packages/phoebix_sync_protocol/lib']);
  });

  test('an error message is found in Telugu with its changing parts', () {
    expect(telugu('Product not found.'), 'ప్రోడక్ట్ కనబడలేదు.');
    expect(telugu('Only 2 of Dolo 650 batch B12 in stock.'), 'Dolo 650 బ్యాచ్ B12 స్టాక్‌లో 2 మాత్రమే ఉంది.');
    expect(telugu('Dolo 650: GST must be a number.'), 'Dolo 650: GST సంఖ్య అయి ఉండాలి.');
    expect(telugu('Something went wrong: Product not found.'), 'ఏదో తప్పు జరిగింది: ప్రోడక్ట్ కనబడలేదు.');
    expect(telugu('A message nobody wrote.'), 'A message nobody wrote.');
  });

  testWidgets('errors show in Telugu, line by line, only when the screens are in Telugu', (tester) async {
    late BuildContext te, en;
    Widget app(Locale locale, void Function(BuildContext) keep) => MaterialApp(locale: locale,
        supportedLocales: L.supportedLocales, localizationsDelegates: L.localizationsDelegates,
        home: Builder(builder: (context) {
          keep(context);
          return const SizedBox();
        }));
    await tester.pumpWidget(app(const Locale('te'), (c) => te = c));
    const message = 'Choose the distributor.\nPurchase not found.';
    expect(shownError(te, message), 'డిస్ట్రిబ్యూటర్‌ను ఎంచుకోండి.\nకొనుగోలు కనబడలేదు.');
    await tester.pumpWidget(app(const Locale('en'), (c) => en = c));
    expect(shownError(en, message), message);
  });

  testWidgets('the shell switches to Telugu and back, and keeps the choice', (tester) async {
    desktop(tester);
    tester.view.physicalSize = const Size(1440, 1300); // the switch is at the foot of the whole menu
    final api = (await tester.runAsync(readyShop))!;
    final saved = <String>[];
    await tester.pumpWidget(PhoebixApp(api: api, saveLanguage: (language) async => saved.add(language)));
    await signIn(tester, 'admin', 'counter-2026');
    await tester.tap(find.text('తెలుగు'));
    await settle(tester);
    expect(find.text('సైన్ అవుట్'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(saved, ['te']);

    await tester.tap(find.text('English'));
    await settle(tester);
    expect(find.text('Sign out'), findsOneWidget);
    expect(saved, ['te', 'en']);
  });

  testWidgets('a device that chose Telugu starts in Telugu', (tester) async {
    desktop(tester);
    final api = (await tester.runAsync(readyShop))!;
    await tester.pumpWidget(PhoebixApp(api: api, language: 'te'));
    await signIn(tester, 'admin', 'counter-2026');
    expect(find.text('సైన్ అవుట్'), findsOneWidget);
    expect(Localizations.localeOf(tester.element(find.text('సైన్ అవుట్'))), const Locale('te'));
  });
}

/// Every page opens in Telugu on each screen size, with nothing overflowing: Telugu words run longer than English.
void everyPageInTelugu() {
  for (final (size, setUp) in [('desktop', desktop), ('phone', phone), ('phone on its side', phoneLandscape)]) {
    testWidgets('$size: every page opens in Telugu', (tester) async {
      setUp(tester);
      await openAsAdmin(tester, 'డాష్‌బోర్డ్', language: 'te');
      final context = tester.element(find.byType(Scaffold).first);
      for (final page in pages.where((p) => !p.headOffice)) {
        await openPage(tester, page.title(context));
        expect(tester.takeException(), isNull, reason: page.key);
      }
    });
  }
}
