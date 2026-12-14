// The screens' words: every English word has its Telugu, and the account menu switches language.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix_owner/state.dart';
import 'package:phoebix_owner/ui/app.dart';

import 'owner_test.dart' show screen, signedIn, tap;
import 'support.dart';

Map<String, Object?> _arb(String name) =>
    (jsonDecode(File('lib/l10n/$name').readAsStringSync()) as Map).cast<String, Object?>();

Set<String> _words(Map<String, Object?> arb) => {for (final key in arb.keys) if (!key.startsWith('@')) key};

void main() {
  test('every English word has a Telugu one', () {
    expect(_words(_arb('app_te.arb')), _words(_arb('app_en.arb')));
  });

  testWidgets('the account menu switches to Telugu, kept for the next launch', (tester) async {
    screen(tester, wide: true);
    final state = await signedIn(Hq());
    await tester.pumpWidget(OwnerApp(state: state));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Account'));
    await tap(tester, find.text('తెలుగు'));
    expect(state.prefs.getString(Keys.language), 'te');
    await tap(tester, find.byTooltip('ఖాతా'));
    expect(find.text('సైన్ అవుట్'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
  });

  for (final wide in [true, false]) {
    testWidgets('every page opens in Telugu on a ${wide ? 'PC' : 'phone'}', (tester) async {
      screen(tester, wide: wide);
      final state = await signedIn(Hq());
      await state.setLanguage('te');
      await tester.pumpWidget(OwnerApp(state: state));
      await tester.pumpAndSettle();
      final nav = find.byType(wide ? NavigationRail : NavigationBar);
      for (final page in ['స్టాక్', 'అమ్మకాలు', 'బదిలీలు', 'ప్రోడక్ట్‌లు', 'సిబ్బంది', 'డాష్‌బోర్డ్']) {
        await tap(tester, find.descendant(of: nav, matching: find.text(page)));
        expect(tester.takeException(), isNull, reason: page);
      }
      expect(find.text('బ్రాంచ్‌లు'), findsOneWidget);
      await tap(tester, wide ? find.descendant(of: nav, matching: find.text('హెచ్చరికలు'))
          : find.byTooltip(RegExp('^హెచ్చరికలు')));
      expect(tester.takeException(), isNull);
    });
  }
}
