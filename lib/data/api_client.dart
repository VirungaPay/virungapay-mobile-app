import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/env.dart';
import 'models/models.dart';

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
      _dio.post('/tips', data: {
        'username': username,
        'amount': amount,
        'purpose': purpose,
      }),
      (_) {},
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
}
