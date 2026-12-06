import 'package:flutter_test/flutter_test.dart';
import 'package:virungapay/data/wallet_qr.dart';

void main() {
  test('wallet QR encode and decode', () {
    expect(walletQrPayload('peter-ugx'), 'virungapay://pay/peter-ugx');
    expect(usernameFromQr('virungapay://pay/peter-ugx'), 'peter-ugx');
    expect(usernameFromQr('@Peter-UGX'), 'peter-ugx');
    expect(usernameFromQr('not-a-wallet!!'), '');
  });
}
