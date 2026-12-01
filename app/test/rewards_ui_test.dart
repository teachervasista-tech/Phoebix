// Rewards & Offers: saving the earning rules (and refusing bad ones), the bonus switches, and an offer's life.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_support.dart';

void main() {
  testWidgets('desktop: rules are checked and saved; a bonus rule switches', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Rewards & Offers');
    expect(find.text('Points earned this month'), findsOneWidget);

    await fill(tester, 'Max % of bill payable with points', '150');
    await tester.tap(find.text('Save rules'));
    await settle(tester);
    expect(find.text('Maximum redemption must be between 1% and 100%.'), findsOneWidget);

    await fill(tester, 'Max % of bill payable with points', '30');
    await tester.tap(find.text('Save rules'));
    await settle(tester);
    expect(api.services.loyalty.loyaltyRules()['redeemMaxPercent'], 30);
    expect(find.textContaining('up to 30% of a bill'), findsOneWidget);

    final refill = api.services.loyalty.loyaltyRules()['refill'];
    await tester.tap(find.text('Refill reminder bonus'));
    await settle(tester);
    expect(api.services.loyalty.loyaltyRules()['refill'], refill != true);
  });

  testWidgets('desktop: an offer is created, turned off and deleted', (tester) async {
    desktop(tester);
    final api = await openAsAdmin(tester, 'Rewards & Offers');
    final before = api.services.loyalty.offers().length;

    await tester.tap(find.text('New offer'));
    await settle(tester);
    await fill(tester, 'Offer name *', 'Monsoon care');
    await fill(tester, 'Discount *', '7.5');
    await fill(tester, 'Valid until *', '2031-07-31');
    await tester.tap(find.widgetWithText(FilledButton, 'Create offer'));
    await settle(tester);
    expect(find.text('Monsoon care'), findsOneWidget);
    expect(find.text('7.5%'), findsOneWidget);

    await tester.tap(find.text('Monsoon care'));
    await settle(tester);
    await tester.tap(find.text('Turn off'));
    await settle(tester);
    expect(api.services.loyalty.usableOffers().where((o) => o['name'] == 'Monsoon care'), isEmpty);
    expect(find.text('Off'), findsWidgets);

    await tester.tap(find.text('Delete'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester);
    expect(api.services.loyalty.offers(), hasLength(before));
    expect(find.text('Monsoon care'), findsNothing);
  });

  testWidgets('phone: rules and offers stack in one scrolling page', (tester) async {
    phone(tester);
    await openAsAdmin(tester, 'Rewards & Offers');
    expect(find.text('Earning & redemption'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Offers'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Offers'), findsOneWidget);
  });
}
