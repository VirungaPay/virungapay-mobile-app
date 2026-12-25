import 'package:flutter_test/flutter_test.dart';
import 'package:virungapay/data/impact_models.dart';
import 'package:virungapay/data/impact_money.dart';

void main() {
  test('receipt lines sum matches total', () {
    final lines = [
      ReceiptLine(
        id: '1',
        recipientType: 'individual',
        label: 'Donation to project',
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
}
