import 'package:flutter_test/flutter_test.dart';

import 'package:phoebix/main.dart';

void main() {
  testWidgets('app starts', (tester) async {
    await tester.pumpWidget(const PhoebixApp());
    expect(find.text('Phoebix'), findsOneWidget);
  });
}
