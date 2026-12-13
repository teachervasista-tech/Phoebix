// The screens' words: every English word has its Telugu, and the account menu switches language.
import 'dart:convert';
import 'dart:io';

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
    await tap(tester, find.byTooltip('Account'));
    expect(find.text('సైన్ అవుట్'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
  });
}
