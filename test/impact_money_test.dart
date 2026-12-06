import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:virungapay/data/impact_models.dart';
import 'package:virungapay/data/impact_money.dart';
import 'package:virungapay/features/pay/impact_flow_screen.dart';

void main() {
  test('receipt lines sum matches total', () {
    final lines = [
      ReceiptLine(
        id: '1',
        recipientType: 'individual',
        label: 'Tip to guide',
        category: 'livelihoods',
        amountMinor: 40000,
        currency: 'UGX',
      ),
      ReceiptLine(
        id: '2',
        recipientType: 'platform_fee',
        label: 'Platform fee',
        category: 'operations',
        amountMinor: 900,
        currency: 'UGX',
        sortOrder: 1,
      ),
    ];
    expect(sumLinesMinor(lines), 40900);
    expect(linesMatchTotal(lines, 40900), isTrue);
    expect(linesMatchTotal(lines, 40000), isFalse);
  });

  testWidgets('RoundUpToggle defaults off and shows amount', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RoundUpToggle(
            enabled: false,
            amountMinor: 1000,
            projectName: 'Bwindi community livelihoods',
            onChanged: (_) {},
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('roundup-toggle')), findsOneWidget);
    expect(find.textContaining('Round up and donate'), findsOneWidget);
    expect(find.textContaining('Bwindi community livelihoods'), findsOneWidget);
    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(checkbox.value, isFalse);
  });
}
