class PublicUser {
  const PublicUser({
    required this.id,
    required this.role,
    required this.firstName,
    required this.lastName,
    required this.name,
    required this.email,
    required this.status,
  });

  final String id;
  final String role;
  final String firstName;
  final String lastName;
  final String name;
  final String email;
  final String status;

  bool get isTourist => role == 'tourist';

  factory PublicUser.fromJson(Map<String, dynamic> json) {
    return PublicUser(
      id: json['id'] as String? ?? '',
      role: json['role'] as String? ?? '',
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      status: json['status'] as String? ?? '',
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
      };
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
  });

  final String id;
  final String? name;
  final String? username;
  final String currency;
  final String balance;
  final bool isDefault;

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: json['id'] as String? ?? '',
      name: json['name'] as String?,
      username: json['username'] as String?,
      currency: json['currency'] as String? ?? '',
      balance: '${json['balance'] ?? '0'}',
      isDefault: json['is_default'] as bool? ?? false,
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
