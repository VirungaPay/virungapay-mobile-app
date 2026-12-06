import 'package:flutter_test/flutter_test.dart';
import 'package:virungapay/data/tip_money.dart';
import 'package:virungapay/features/pay/tip_flow_screen.dart';
import 'package:flutter/material.dart';

void main() {
  test('fee and total maths', () {
    expect(feeMinor(40000), 900);
    expect(totalMinor(40000), 40900);
  });

  testWidgets('TipTotals insufficient balance path', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TipTotals(amountMinor: 40000, availableMinor: 1000),
        ),
      ),
    );
    expect(find.textContaining('Not enough balance'), findsOneWidget);
    expect(find.textContaining('UGX 900'), findsOneWidget);
  });
}
