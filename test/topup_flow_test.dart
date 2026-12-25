import 'package:flutter_test/flutter_test.dart';
import 'package:virungapay/data/country_codes.dart';
import 'package:virungapay/data/models/models.dart';
import 'package:virungapay/data/topup_models.dart';

void main() {
  test('quote json shows locked usd fee rate and ugx', () {
    final quote = TopUpQuote.fromJson({
      'id': 'q1',
      'usd_cents': 1000,
      'fee_cents': 50,
      'ugx_minor': 35150,
      'reference_rate': '3700',
      'markup_bps': 0,
      'expires_at': '2026-12-25T16:00:00Z',
    });
    expect(formatUsdCents(quote.usdCents), r'$10.00');
    expect(formatUsdCents(quote.feeCents), r'$0.50');
    expect(quote.referenceRate, '3700');
    expect(formatTopUpRate('3000.00000000'), '3000');
    expect(quote.ugxMinor, 35150);
    expect(usdInputToCents('10.50'), 1050);
  });

  test('status copy covers pending failed expired timeout and offline', () {
    expect(topUpStatusCopy('PAID_PENDING_CLEARANCE'), contains('pending'));
    expect(topUpStatusCopy('FAILED'), contains('failed'));
    expect(topUpStatusCopy('EXPIRED'), contains('expired'));
    expect(topUpStatusCopy('AWAITING_PAYMENT', timedOut: true), contains('timed out'));
    expect(topUpStatusCopy('', offline: true), contains('No network'));
  });

  test('country code select splits and rebuilds an international phone', () {
    final split = splitInternationalPhone('+256700000016');
    expect(split.dialCode, '+256');
    expect(split.local, '700000016');
    expect(composeInternationalPhone('+256', '0700000016'), '+256700000016');
    expect(splitInternationalPhone('+447911123456').dialCode, '+44');
  });

  test('profile json keeps the international phone', () {
    final user = PublicUser.fromJson({
      'id': 'u1',
      'role': 'tourist',
      'first_name': 'Amina',
      'last_name': 'Nalwoga',
      'name': 'Amina Nalwoga',
      'email': 'tourist@virungapay.demo',
      'status': 'active',
      'kyc_status': 'verified',
      'phone': '+256700000010',
    });
    expect(user.phone, '+256700000010');
    expect(user.toJson()['phone'], '+256700000010');
  });

  test('wallet parsing keeps available and pending apart', () {
    final wallet = Wallet.fromJson({
      'id': 'w1',
      'currency': 'UGX',
      'balance': '500.00',
      'available': '500.00',
      'pending': '37000.00',
      'frozen': false,
      'is_default': true,
    });
    expect(wallet.availableBalance, '500.00');
    expect(wallet.pendingBalance, '37000.00');
    expect(wallet.spendableMinor, 500);

    final frozen = Wallet.fromJson({
      'id': 'w1',
      'currency': 'UGX',
      'balance': '-200.00',
      'available': '-200.00',
      'pending': '0.00',
      'frozen': true,
      'is_default': true,
    });
    expect(frozen.spendableMinor, 0);

    final snap = WalletSnapshot.fromJson({
      'available': '500.00',
      'pending': '37000.00',
      'frozen': false,
      'currency': 'UGX',
    });
    expect(snap.available, '500.00');
    expect(snap.pending, '37000.00');
  });
}
