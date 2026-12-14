// The screens' words: every English word has its Telugu, and the account menu switches language.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix_owner/l10n/errors_te.dart';
import 'package:phoebix_owner/state.dart';
import 'package:phoebix_owner/ui/app.dart';
import 'package:phoebix_owner/ui/words.dart' show telugu;

import 'owner_test.dart' show screen, signedIn, tap, type;
import 'support.dart';

Map<String, Object?> _arb(String name) =>
    (jsonDecode(File('lib/l10n/$name').readAsStringSync()) as Map).cast<String, Object?>();

Set<String> _words(Map<String, Object?> arb) => {for (final key in arb.keys) if (!key.startsWith('@')) key};

void main() {
  test('every English word has a Telugu one', () {
    expect(_words(_arb('app_te.arb')), _words(_arb('app_en.arb')));
  });

  test('every owner-app error message in Telugu is still made, word for word, by the app', () {
    final sources = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart') && !file.path.contains('l10n')) file.readAsStringSync(),
    ].join('\n')
        // 'a ' 'b' across lines is one string; \' is a quote
        .replaceAll(RegExp(r"""['"]\s*\n\s*['"]"""), '').replaceAll(r"\'", "'");
    final hole = RegExp(r'\{\d+\}');
    for (final MapEntry(key: en, value: te) in teluguErrors.entries) {
      for (final piece in en.split(hole).where((p) => p.trim().length > 3)) {
        expect(sources.contains(piece), isTrue, reason: 'no longer in the sources: "$piece" of "$en"');
      }
      expect({for (final m in hole.allMatches(te)) m[0]}.difference({for (final m in hole.allMatches(en)) m[0]}),
          isEmpty, reason: te);
    }
  });

  test("the head office's and the app's own messages are found in Telugu", () {
    expect(telugu('The two new passwords are not the same.'), 'రెండు కొత్త పాస్‌వర్డ్‌లు ఒకేలా లేవు.');
    expect(telugu('The username ravi is already taken at KPHB.'), 'యూజర్‌నేమ్ ravi KPHB లో ఇప్పటికే వాడుకలో ఉంది.');
    expect(telugu('Selling price cannot be higher than MRP.'), 'అమ్మకపు ధర MRP కంటే ఎక్కువ ఉండకూడదు.');
  });

  testWidgets('a wrong password is refused in Telugu', (tester) async {
    screen(tester, wide: true);
    final hq = Hq();
    await hq.store.addOwner(hq.org, 'ravi', 'Ravi Kumar');
    final state = await hq.app(saved: {Keys.language: 'te'});
    await tester.pumpWidget(OwnerApp(state: state));
    await tester.pumpAndSettle();
    await type(tester, 'హెడ్ ఆఫీస్ చిరునామా', server);
    await type(tester, 'యూజర్‌నేమ్', 'ravi');
    await type(tester, 'పాస్‌వర్డ్', 'not-the-password');
    await tap(tester, find.widgetWithText(FilledButton, 'సైన్ ఇన్'));
    expect(find.text('యూజర్‌నేమ్ లేదా పాస్‌వర్డ్ తప్పు.'), findsOneWidget);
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
