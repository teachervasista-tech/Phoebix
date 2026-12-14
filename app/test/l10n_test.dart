// The screens' words: every English word has its Telugu, and the shell switches language.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/ui/app.dart';
import 'package:phoebix/ui/state.dart' show pages;
import 'package:phoebix/ui/words.dart';

import 'ui_support.dart';

Map<String, Object?> _arb(String name) =>
    (jsonDecode(File('lib/l10n/$name').readAsStringSync()) as Map).cast<String, Object?>();

Set<String> _words(Map<String, Object?> arb) => {for (final key in arb.keys) if (!key.startsWith('@')) key};

final _placeholder = RegExp(r'\{(\w+)\}');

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
