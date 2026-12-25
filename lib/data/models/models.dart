class PublicUser {
  const PublicUser({
    required this.id,
    required this.role,
    required this.firstName,
    required this.lastName,
    required this.name,
    required this.email,
    required this.status,
    this.kycStatus = 'none',
    this.phone = '',
    this.avatarUrl,
  });

  final String id;
  final String role;
  final String firstName;
  final String lastName;
  final String name;
  final String email;
  final String status;
  final String kycStatus;
  final String phone;
  /// Cloudinary HTTPS URL when set. Nullable so older in-memory sessions survive hot reload.
  final String? avatarUrl;

  bool get isTourist => role == 'tourist';
  bool get isGuide => role == 'guide';
  bool get isMobileUser => isTourist || isGuide;
  bool get isKycVerified => kycStatus == 'verified';

  factory PublicUser.fromJson(Map<String, dynamic> json) {
    final avatar = _jsonString(json['avatar_url']);
    return PublicUser(
      id: _jsonString(json['id']),
      role: _jsonString(json['role']),
      firstName: _jsonString(json['first_name']),
      lastName: _jsonString(json['last_name']),
      name: _jsonString(json['name']),
      email: _jsonString(json['email']),
      status: _jsonString(json['status']),
      kycStatus: _jsonString(json['kyc_status'], 'none'),
      phone: _jsonString(json['phone']),
      avatarUrl: avatar.isEmpty ? null : avatar,
    );
  }

  PublicUser copyWith({String? kycStatus, String? phone, String? avatarUrl}) {
    return PublicUser(
      id: id,
      role: role,
      firstName: firstName,
      lastName: lastName,
      name: name,
      email: email,
      status: status,
      kycStatus: kycStatus ?? this.kycStatus,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'first_name': firstName,
        'last_name': lastName,
        'name': name,
        'email': email,
        'status': status,
        'kyc_status': kycStatus,
        if (phone.isNotEmpty) 'phone': phone,
        if (avatarUrl != null && avatarUrl!.isNotEmpty) 'avatar_url': avatarUrl,
      };
}

String _jsonString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  if (value is String) return value;
  return value.toString();
}

class Session {
  const Session({required this.token, required this.user});

  final String token;
  final PublicUser user;

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      token: json['token'] as String? ?? '',
      user: PublicUser.fromJson(json['user'] as Map<String, dynamic>? ?? {}),
    );
  }

  Map<String, dynamic> toJson() => {
        'token': token,
        'user': user.toJson(),
      };
}

class Wallet {
  const Wallet({
    required this.id,
    this.name,
    this.username,
    required this.currency,
    required this.balance,
    required this.isDefault,
    this.available,
    this.pending,
    this.frozen = false,
  });

  final String id;
  final String? name;
  final String? username;
  final String currency;
  final String balance;
  final bool isDefault;
  final String? available;
  final String? pending;
  final bool frozen;

  String get availableBalance => (available == null || available!.isEmpty) ? balance : available!;
  String get pendingBalance => (pending == null || pending!.isEmpty) ? '0' : pending!;

  int get spendableMinor {
    if (frozen) return 0;
    final n = double.tryParse(availableBalance) ?? 0;
    if (n < 0) return 0;
    return n.truncate();
  }

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: json['id'] as String? ?? '',
      name: json['name'] as String?,
      username: json['username'] as String?,
      currency: json['currency'] as String? ?? '',
      balance: '${json['balance'] ?? '0'}',
      isDefault: json['is_default'] as bool? ?? false,
      available: json['available'] == null ? null : '${json['available']}',
      pending: json['pending'] == null ? null : '${json['pending']}',
      frozen: json['frozen'] as bool? ?? false,
    );
  }

  Wallet copyWith({String? name, String? username}) {
    return Wallet(
      id: id,
      name: name ?? this.name,
      username: username ?? this.username,
      currency: currency,
      balance: balance,
      isDefault: isDefault,
      available: available,
      pending: pending,
      frozen: frozen,
    );
  }
}

class WalletLookup {
  const WalletLookup({
    required this.username,
    required this.name,
    required this.currency,
    required this.kind,
  });

  final String username;
  final String name;
  final String currency;
  final String kind;

  factory WalletLookup.fromJson(Map<String, dynamic> json) {
    return WalletLookup(
      username: json['username'] as String? ?? '',
      name: json['name'] as String? ?? '',
      currency: json['currency'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
    );
  }
}

class Payment {
  const Payment({
    required this.id,
    required this.kind,
    required this.direction,
    required this.amount,
    required this.currency,
    this.invoiceNumber,
    this.counterparty,
    required this.createdAt,
  });

  final String id;
  final String kind;
  final String direction;
  final String amount;
  final String currency;
  final String? invoiceNumber;
  final String? counterparty;
  final String createdAt;

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
      direction: json['direction'] as String? ?? 'out',
      amount: '${json['amount'] ?? '0'}',
      currency: json['currency'] as String? ?? '',
      invoiceNumber: json['invoice_number'] as String?,
      counterparty: json['counterparty'] as String?,
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}

class Trip {
  const Trip({
    required this.id,
    required this.title,
    this.businessName,
    required this.startsOn,
    required this.endsOn,
    required this.currency,
    required this.amountDue,
    required this.status,
  });

  final String id;
  final String title;
  final String? businessName;
  final String startsOn;
  final String endsOn;
  final String currency;
  final String amountDue;
  final String status;

  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      businessName: json['business_name'] as String?,
      startsOn: json['starts_on'] as String? ?? '',
      endsOn: json['ends_on'] as String? ?? '',
      currency: json['currency'] as String? ?? '',
      amountDue: '${json['amount_due'] ?? '0'}',
      status: json['status'] as String? ?? '',
    );
  }
}

class ApiError implements Exception {
  ApiError(this.message, this.code);

  final String message;
  final String code;

  @override
  String toString() => message;
}

String actionNotice(Object error) {
  if (error is ApiError) {
    switch (error.code) {
      case 'insufficient_balance':
        return 'This wallet does not have enough for that amount.';
      case 'fee_too_large':
        return 'The fee is larger than the amount.';
      case 'fee_not_set':
        return 'No fee has been set for this payment.';
      case 'wallet_not_found':
        return 'No wallet uses that username.';
      case 'not_crew':
        return 'Tips go to a guide or a driver.';
      case 'not_operator':
        return 'Payments for a service go to a tour operator.';
      case 'unsupported_currency':
        return 'This payment uses a UGX wallet.';
      case 'not_ready':
        return 'A wallet needed for this payment is not set up yet.';
      case 'phone_required':
        return 'Add an international phone number to your profile.';
      case 'invalid_phone':
        return 'Use an international number such as +256700000000.';
      case 'phone_taken':
        return 'That phone number is already on another account.';
      case 'payee_not_payable':
        return 'Only verified payees can be tipped.';
      case 'tip_too_large':
        return 'That tip is above the limit.';
      case 'daily_tip_limit':
        return 'Daily tip limit reached.';
      default:
        return error.message.isNotEmpty ? error.message : 'Something went wrong. Try again.';
    }
  }
  if (error is Exception) {
    final text = error.toString().replaceFirst('Exception: ', '');
    if (text.isNotEmpty) return text;
  }
  return 'Something went wrong. Try again.';
}

String roleLabel(String role) {
  switch (role) {
    case 'operator_owner':
      return 'Tour operator';
    case 'guide':
      return 'Guide';
    case 'driver':
      return 'Driver';
    case 'tourist':
      return 'Tourist';
    default:
      return role;
  }
}
