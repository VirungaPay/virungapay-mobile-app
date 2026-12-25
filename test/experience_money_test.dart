import 'package:flutter_test/flutter_test.dart';
import 'package:virungapay/data/experience_money.dart';

void main() {
  test('formats USD and approximate UGX at rate', () {
    expect(formatUsdMinor(5000), r'$50.00');
    expect(usdMinorToUgx(5000, 4000), 200000);
    expect(formatUgxApproxFromUsd(5000, 4000), '≈ UGX 200,000');
    expect(touristDisplayPrice(5000, 'USD', 4000), 'UGX 200,000');
    expect(estimateChargeUgx(5000, '3700'), usdMinorToUgx(5000, 3700));
  });

  test('insufficient balance path compares charge to available', () {
    final charge = estimateChargeUgx(5000, 3700);
    expect(charge > 1000, isTrue);
    expect(charge > 500000, isFalse);
  });
}
