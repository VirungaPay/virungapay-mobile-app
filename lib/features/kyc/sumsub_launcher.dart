import 'package:flutter/foundation.dart';
import 'package:flutter_idensic_mobile_sdk_plugin/flutter_idensic_mobile_sdk_plugin.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';

Future<SNSMobileSDKResult> launchSumsubKyc(WidgetRef ref) async {
  final api = ref.read(apiClientProvider);

  Future<String> fetchToken() async {
    final token = await api.kycAccessToken();
    if (token.isEmpty) {
      throw Exception('Could not start identity verification.');
    }
    return token;
  }

  final accessToken = await fetchToken();

  final sdk = SNSMobileSDK.init(accessToken, () async {
        try {
          return await fetchToken();
        } catch (_) {
          return null;
        }
      })
      .withHandlers(
        onStatusChanged: (newStatus, prevStatus) {
          debugPrint('Sumsub status: $prevStatus -> $newStatus');
        },
      )
      .withDebug(kDebugMode)
      .build();

  return sdk.launch();
}
