import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/env.dart';
import 'experience_models.dart';
import 'impact_models.dart';
import 'models/models.dart';
import 'tip_models.dart';

typedef TokenReader = Future<String?> Function();
typedef UnauthorizedHandler = Future<void> Function();

class ApiClient {
  ApiClient({
    required this._tokenReader,
    this._onUnauthorized,
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: '${AppEnv.apiUrl}/v1',
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 30),
                headers: {'content-type': 'application/json', 'accept': 'application/json'},
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenReader();
          if (token != null && token.isNotEmpty) {
            options.headers['authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            await _onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final TokenReader _tokenReader;
  final UnauthorizedHandler? _onUnauthorized;

  Future<T> _parse<T>(Future<Response<dynamic>> future, T Function(dynamic data) map) async {
    try {
      final response = await future;
      if (response.statusCode == 204) return map(null);
      return map(response.data);
    } on DioException catch (error) {
      throw _toApiError(error);
    }
  }

  ApiError _toApiError(DioException error) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final err = data['error'];
      if (err is Map<String, dynamic>) {
        return ApiError(
          err['message'] as String? ?? 'Something went wrong. Try again.',
          err['code'] as String? ?? 'request_failed',
        );
      }
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return ApiError('Could not reach the server. Check your connection.', 'network_error');
    }
    return ApiError('Something went wrong. Try again.', 'request_failed');
  }

  Future<Map<String, dynamic>> registerTourist({
    required String firstName,
    required String lastName,
    required String email,
  }) {
    return _parse(
      _dio.post('/auth/tourists', data: {
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
      }),
      (data) => data as Map<String, dynamic>,
    );
  }

  Future<String> requestLoginCode(String email) {
    return _parse(
      _dio.post('/auth/login-code', data: {'email': email}),
      (data) => (data as Map<String, dynamic>)['message'] as String? ?? 'Code sent.',
    );
  }

  Future<Session> confirmLoginCode(String email, String code) {
    return _parse(
      _dio.post('/auth/login-code/verify', data: {'email': email, 'code': code}),
      (data) => Session.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<Session> loginWithPassword(String email, String password) {
    return _parse(
      _dio.post('/auth/login', data: {'email': email, 'password': password}),
      (data) => Session.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<Wallet>> myWallets() {
    return _parse(
      _dio.get('/wallets/mine'),
      (data) {
        final list = (data as Map<String, dynamic>)['wallets'] as List<dynamic>? ?? [];
        return list.map((e) => Wallet.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<WalletLookup> lookupWallet(String username) {
    return _parse(
      _dio.get('/wallets/lookup', queryParameters: {'username': username}),
      (data) => WalletLookup.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<Wallet> renameWallet(String id, {required String name, required String username}) {
    return _parse(
      _dio.patch('/wallets/$id', data: {'name': name, 'username': username}),
      (data) => Wallet.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<Payment>> payments() {
    return _parse(
      _dio.get('/transactions'),
      (data) {
        final list = (data as Map<String, dynamic>)['payments'] as List<dynamic>? ?? [];
        return list.map((e) => Payment.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<List<Trip>> myItineraries() {
    return _parse(
      _dio.get('/itineraries/mine'),
      (data) {
        final list = (data as Map<String, dynamic>)['itineraries'] as List<dynamic>? ?? [];
        return list.map((e) => Trip.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<void> topUpCard({required String amount, required String last4}) {
    return _parse(
      _dio.post('/wallets/topup', data: {'amount': amount, 'last4': last4}),
      (_) {},
    );
  }

  Future<void> sendMobileMoney({
    required String network,
    required String phone,
    required String amount,
  }) {
    return _parse(
      _dio.post('/mobile-money', data: {
        'network': network,
        'phone': phone,
        'amount': amount,
      }),
      (_) {},
    );
  }

  Future<void> sendTip({
    required String username,
    required String amount,
    required String purpose,
  }) {
    return _parse(
      _dio.post('/crew-tips', data: {
        'username': username,
        'amount': amount,
        'purpose': purpose,
      }),
      (_) {},
    );
  }

  Future<List<GuideEntry>> fetchGuide({String? region, String? kind}) {
    return _parse(
      _dio.get('/guide', queryParameters: {
        if (region != null && region.isNotEmpty) 'region': region,
        if (kind != null && kind.isNotEmpty) 'kind': kind,
      }),
      (data) {
        final list = (data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
        return list.map((e) => GuideEntry.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<PublicPayee> resolvePayee(String token) {
    return _parse(
      _dio.get('/payees/resolve', queryParameters: {'token': token}),
      (data) => PublicPayee.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<FairTip> createFairTip({
    required String payeeId,
    required int amountMinor,
    String currency = 'UGX',
    String? message,
    required String idempotencyKey,
  }) {
    return _parse(
      _dio.post(
        '/tips',
        data: {
          'payee_id': payeeId,
          'amount_minor': amountMinor,
          'currency': currency,
          if (message != null && message.isNotEmpty) 'message': message,
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      (data) => FairTip.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<FairTip>> splitFairTips({
    required List<Map<String, dynamic>> items,
    String? message,
    required String idempotencyKey,
  }) {
    return _parse(
      _dio.post(
        '/tips/split',
        data: {
          'items': items,
          if (message != null && message.isNotEmpty) 'message': message,
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      (data) {
        final list = (data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
        return list.map((e) => FairTip.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<({List<FairTip> items, String? nextCursor})> listFairTips({String? cursor, int limit = 20}) {
    return _parse(
      _dio.get('/tips', queryParameters: {
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        'limit': limit,
      }),
      (data) {
        final map = data as Map<String, dynamic>;
        final list = map['items'] as List<dynamic>? ?? [];
        return (
          items: list.map((e) => FairTip.fromJson(e as Map<String, dynamic>)).toList(),
          nextCursor: map['next_cursor'] as String?,
        );
      },
    );
  }

  Future<({List<ImpactReceipt> items, String? nextCursor})> listReceipts({String? cursor, int limit = 20}) {
    return _parse(
      _dio.get('/receipts', queryParameters: {
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        'limit': limit,
      }),
      (data) {
        final map = data as Map<String, dynamic>;
        final list = map['items'] as List<dynamic>? ?? [];
        return (
          items: list.map((e) => ImpactReceipt.fromJson(e as Map<String, dynamic>)).toList(),
          nextCursor: map['next_cursor'] as String?,
        );
      },
    );
  }

  Future<ImpactReceipt> getReceipt(String id) {
    return _parse(
      _dio.get('/receipts/$id'),
      (data) => ImpactReceipt.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ImpactSummary> impactSummary({String? from, String? to}) {
    return _parse(
      _dio.get('/impact/summary', queryParameters: {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
      }),
      (data) => ImpactSummary.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<ImpactProject>> listImpactProjects() {
    return _parse(
      _dio.get('/impact/projects'),
      (data) {
        final list = (data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
        return list.map((e) => ImpactProject.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<Donation> createDonation({
    required String projectId,
    required int amountMinor,
    String currency = 'UGX',
    bool isRoundup = false,
    required String idempotencyKey,
  }) {
    return _parse(
      _dio.post(
        '/donations',
        data: {
          'project_id': projectId,
          'amount_minor': amountMinor,
          'currency': currency,
          'is_roundup': isRoundup,
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      (data) => Donation.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ShareLink> createImpactShare({String scope = 'summary', int? expiresInHours}) {
    return _parse(
      _dio.post('/impact/share', data: {
        'scope': scope,
        if (expiresInHours != null) 'expires_in_hours': expiresInHours,
      }),
      (data) => ShareLink.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<void> revokeImpactShare(String id) {
    return _parse(_dio.delete('/impact/share/$id'), (_) {});
  }

  Future<ImpactReceipt?> findReceiptBySource(String sourceType, String sourceId) async {
    final page = await listReceipts(limit: 50);
    for (final r in page.items) {
      if (r.sourceType == sourceType && r.sourceId == sourceId) return r;
    }
    return null;
  }

  Future<({List<Experience> items, int total, int page, int pageSize})> listExperiences({
    String? region,
    String? kind,
    String? category,
    String? date,
    int? minPrice,
    int? maxPrice,
    int? partySize,
    int page = 1,
    int pageSize = 10,
  }) {
    return _parse(
      _dio.get('/experiences', queryParameters: {
        if (region != null && region.isNotEmpty) 'region': region,
        if (kind != null && kind.isNotEmpty) 'kind': kind,
        if (category != null && category.isNotEmpty) 'category': category,
        if (date != null && date.isNotEmpty) 'date': date,
        if (minPrice != null) 'min_price': minPrice,
        if (maxPrice != null) 'max_price': maxPrice,
        if (partySize != null) 'party_size': partySize,
        'page': page,
        'page_size': pageSize,
      }),
      (data) {
        final map = data as Map<String, dynamic>;
        final list = map['items'] as List<dynamic>? ?? [];
        return (
          items: list.map((e) => Experience.fromJson(e as Map<String, dynamic>)).toList(),
          total: (map['total'] as num?)?.toInt() ?? list.length,
          page: (map['page'] as num?)?.toInt() ?? page,
          pageSize: (map['page_size'] as num?)?.toInt() ?? pageSize,
        );
      },
    );
  }

  Future<Experience> getExperience(String slug) {
    return _parse(
      _dio.get('/experiences/$slug'),
      (data) => Experience.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ExperienceBooking> createBooking({
    required String experienceId,
    required String slotId,
    required int partySize,
    String currency = 'UGX',
    required String idempotencyKey,
  }) {
    return _parse(
      _dio.post(
        '/bookings',
        data: {
          'experience_id': experienceId,
          'slot_id': slotId,
          'party_size': partySize,
          'currency': currency,
        },
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      (data) => ExperienceBooking.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<ExperienceBooking>> listBookings() {
    return _parse(
      _dio.get('/bookings'),
      (data) {
        final list = (data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
        return list.map((e) => ExperienceBooking.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<ExperienceBooking> getBooking(String id) {
    return _parse(
      _dio.get('/bookings/$id'),
      (data) => ExperienceBooking.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<CancelPreview> cancelPreview(String id) {
    return _parse(
      _dio.get('/bookings/$id/cancel-preview'),
      (data) => CancelPreview.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ExperienceBooking> cancelBooking(String id) {
    return _parse(
      _dio.post('/bookings/$id/cancel', data: {}),
      (data) => ExperienceBooking.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<Experience>> listGuideExperiences() {
    return _parse(
      _dio.get('/guide/experiences'),
      (data) {
        final list = (data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
        return list.map((e) => Experience.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<Experience> getGuideExperience(String id) {
    return _parse(
      _dio.get('/guide/experiences/$id'),
      (data) => Experience.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<Experience> createGuideExperience(Map<String, dynamic> body) {
    return _parse(
      _dio.post('/guide/experiences', data: body),
      (data) => Experience.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<Experience> updateGuideExperience(String id, Map<String, dynamic> body) {
    return _parse(
      _dio.put('/guide/experiences/$id', data: body),
      (data) => Experience.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<Experience> submitGuideExperience(String id) {
    return _parse(
      _dio.post('/guide/experiences/$id/submit', data: {}),
      (data) => Experience.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<ExperienceSlot>> listGuideSlots(String experienceId) {
    return _parse(
      _dio.get('/guide/experiences/$experienceId/slots'),
      (data) {
        final list = (data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
        return list.map((e) => ExperienceSlot.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<ExperienceSlot> createGuideSlot(String experienceId, {required DateTime startsAt, required int capacity}) {
    return _parse(
      _dio.post('/guide/experiences/$experienceId/slots', data: {
        'starts_at': startsAt.toUtc().toIso8601String(),
        'capacity': capacity,
      }),
      (data) => ExperienceSlot.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<ExperienceSlot>> bulkCreateGuideSlots(
    String experienceId, {
    required DateTime startsAt,
    required DateTime endsAt,
    required int capacity,
    List<String>? dailyTimes,
    List<int>? weekdays,
  }) {
    return _parse(
      _dio.post('/guide/experiences/$experienceId/slots/bulk', data: {
        'starts_at': startsAt.toUtc().toIso8601String(),
        'ends_at': endsAt.toUtc().toIso8601String(),
        'capacity': capacity,
        if (dailyTimes != null) 'daily_times': dailyTimes,
        if (weekdays != null) 'weekdays': weekdays,
      }),
      (data) {
        final list = (data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
        return list.map((e) => ExperienceSlot.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<void> deleteGuideSlot(String slotId) async {
    try {
      await _dio.delete('/guide/slots/$slotId');
    } on DioException catch (error) {
      throw _toApiError(error);
    }
  }

  Future<List<ExperienceBooking>> listGuideBookings() {
    return _parse(
      _dio.get('/guide/bookings'),
      (data) {
        final list = (data as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
        return list.map((e) => ExperienceBooking.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
  }

  Future<Uint8List> downloadStatement(String walletId) async {
    try {
      final response = await _dio.get<List<int>>(
        '/wallets/$walletId/statement',
        queryParameters: {'format': 'pdf'},
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? []);
    } on DioException catch (error) {
      throw _toApiError(error);
    }
  }

  Future<PublicUser> me() {
    return _parse(_dio.get('/me'), (data) => PublicUser.fromJson(data as Map<String, dynamic>));
  }

  /// Multipart image upload. [purpose] is `profile` (≤2MB) or `experience` (≤4MB).
  Future<String> uploadImage(File file, {required String purpose}) {
    final name = file.path.split(Platform.pathSeparator).last;
    return _parse(
      _dio.post(
        '/uploads',
        data: FormData.fromMap({
          'purpose': purpose,
          'file': MultipartFile.fromFileSync(file.path, filename: name),
        }),
        options: Options(contentType: 'multipart/form-data'),
      ),
      (data) => (data as Map<String, dynamic>)['url'] as String? ?? '',
    );
  }

  Future<PublicUser> updateAvatar(String avatarUrl) {
    return _parse(
      _dio.patch('/me/avatar', data: {'avatar_url': avatarUrl}),
      (data) => PublicUser.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<String> kycAccessToken() {
    return _parse(
      _dio.post('/kyc/access-token'),
      (data) => (data as Map<String, dynamic>)['token'] as String? ?? '',
    );
  }

  Future<String> syncKyc() {
    return _parse(
      _dio.post('/kyc/sync'),
      (data) => (data as Map<String, dynamic>)['kyc_status'] as String? ?? 'none',
    );
  }
}
