class CountryDialCode {
  const CountryDialCode({
    required this.iso,
    required this.name,
    required this.dialCode,
    required this.flag,
  });

  final String iso;
  final String name;
  final String dialCode;
  final String flag;

  String get label => '$flag  $dialCode';
}

const defaultCountryDialCode = '+256';

/// Tourist and East African codes. Longest dial codes are matched first when
/// splitting a stored E.164 number.
const countryDialCodes = <CountryDialCode>[
  CountryDialCode(iso: 'UG', name: 'Uganda', dialCode: '+256', flag: '🇺🇬'),
  CountryDialCode(iso: 'KE', name: 'Kenya', dialCode: '+254', flag: '🇰🇪'),
  CountryDialCode(iso: 'TZ', name: 'Tanzania', dialCode: '+255', flag: '🇹🇿'),
  CountryDialCode(iso: 'RW', name: 'Rwanda', dialCode: '+250', flag: '🇷🇼'),
  CountryDialCode(iso: 'BI', name: 'Burundi', dialCode: '+257', flag: '🇧🇮'),
  CountryDialCode(iso: 'SS', name: 'South Sudan', dialCode: '+211', flag: '🇸🇸'),
  CountryDialCode(iso: 'CD', name: 'DR Congo', dialCode: '+243', flag: '🇨🇩'),
  CountryDialCode(iso: 'US', name: 'United States', dialCode: '+1', flag: '🇺🇸'),
  CountryDialCode(iso: 'CA', name: 'Canada', dialCode: '+1', flag: '🇨🇦'),
  CountryDialCode(iso: 'GB', name: 'United Kingdom', dialCode: '+44', flag: '🇬🇧'),
  CountryDialCode(iso: 'IE', name: 'Ireland', dialCode: '+353', flag: '🇮🇪'),
  CountryDialCode(iso: 'DE', name: 'Germany', dialCode: '+49', flag: '🇩🇪'),
  CountryDialCode(iso: 'FR', name: 'France', dialCode: '+33', flag: '🇫🇷'),
  CountryDialCode(iso: 'NL', name: 'Netherlands', dialCode: '+31', flag: '🇳🇱'),
  CountryDialCode(iso: 'BE', name: 'Belgium', dialCode: '+32', flag: '🇧🇪'),
  CountryDialCode(iso: 'IT', name: 'Italy', dialCode: '+39', flag: '🇮🇹'),
  CountryDialCode(iso: 'ES', name: 'Spain', dialCode: '+34', flag: '🇪🇸'),
  CountryDialCode(iso: 'PT', name: 'Portugal', dialCode: '+351', flag: '🇵🇹'),
  CountryDialCode(iso: 'CH', name: 'Switzerland', dialCode: '+41', flag: '🇨🇭'),
  CountryDialCode(iso: 'AT', name: 'Austria', dialCode: '+43', flag: '🇦🇹'),
  CountryDialCode(iso: 'SE', name: 'Sweden', dialCode: '+46', flag: '🇸🇪'),
  CountryDialCode(iso: 'NO', name: 'Norway', dialCode: '+47', flag: '🇳🇴'),
  CountryDialCode(iso: 'DK', name: 'Denmark', dialCode: '+45', flag: '🇩🇰'),
  CountryDialCode(iso: 'FI', name: 'Finland', dialCode: '+358', flag: '🇫🇮'),
  CountryDialCode(iso: 'PL', name: 'Poland', dialCode: '+48', flag: '🇵🇱'),
  CountryDialCode(iso: 'AE', name: 'United Arab Emirates', dialCode: '+971', flag: '🇦🇪'),
  CountryDialCode(iso: 'SA', name: 'Saudi Arabia', dialCode: '+966', flag: '🇸🇦'),
  CountryDialCode(iso: 'QA', name: 'Qatar', dialCode: '+974', flag: '🇶🇦'),
  CountryDialCode(iso: 'ZA', name: 'South Africa', dialCode: '+27', flag: '🇿🇦'),
  CountryDialCode(iso: 'NG', name: 'Nigeria', dialCode: '+234', flag: '🇳🇬'),
  CountryDialCode(iso: 'GH', name: 'Ghana', dialCode: '+233', flag: '🇬🇭'),
  CountryDialCode(iso: 'ET', name: 'Ethiopia', dialCode: '+251', flag: '🇪🇹'),
  CountryDialCode(iso: 'EG', name: 'Egypt', dialCode: '+20', flag: '🇪🇬'),
  CountryDialCode(iso: 'IN', name: 'India', dialCode: '+91', flag: '🇮🇳'),
  CountryDialCode(iso: 'CN', name: 'China', dialCode: '+86', flag: '🇨🇳'),
  CountryDialCode(iso: 'JP', name: 'Japan', dialCode: '+81', flag: '🇯🇵'),
  CountryDialCode(iso: 'KR', name: 'South Korea', dialCode: '+82', flag: '🇰🇷'),
  CountryDialCode(iso: 'SG', name: 'Singapore', dialCode: '+65', flag: '🇸🇬'),
  CountryDialCode(iso: 'AU', name: 'Australia', dialCode: '+61', flag: '🇦🇺'),
  CountryDialCode(iso: 'NZ', name: 'New Zealand', dialCode: '+64', flag: '🇳🇿'),
  CountryDialCode(iso: 'BR', name: 'Brazil', dialCode: '+55', flag: '🇧🇷'),
  CountryDialCode(iso: 'MX', name: 'Mexico', dialCode: '+52', flag: '🇲🇽'),
];

class SplitPhone {
  const SplitPhone({required this.dialCode, required this.local});

  final String dialCode;
  final String local;
}

SplitPhone splitInternationalPhone(String raw, {String fallbackDialCode = defaultCountryDialCode}) {
  var phone = raw.trim().replaceAll(RegExp(r'[\s-]'), '');
  if (phone.startsWith('00')) {
    phone = '+${phone.substring(2)}';
  }
  if (!phone.startsWith('+')) {
    return SplitPhone(dialCode: fallbackDialCode, local: _nationalDigits(phone));
  }
  final codes = countryDialCodes.map((c) => c.dialCode).toSet().toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final code in codes) {
    if (phone.startsWith(code) && phone.length > code.length) {
      return SplitPhone(dialCode: code, local: _nationalDigits(phone.substring(code.length)));
    }
  }
  return SplitPhone(dialCode: fallbackDialCode, local: _nationalDigits(phone.replaceFirst('+', '')));
}

String composeInternationalPhone(String dialCode, String local) {
  final digits = _nationalDigits(local);
  if (digits.isEmpty) return '';
  return '$dialCode$digits';
}

String _nationalDigits(String raw) {
  return raw.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^0+'), '');
}

CountryDialCode countryDialCodeFor(String dialCode) {
  return countryDialCodes.firstWhere(
    (country) => country.dialCode == dialCode,
    orElse: () => countryDialCodes.first,
  );
}
