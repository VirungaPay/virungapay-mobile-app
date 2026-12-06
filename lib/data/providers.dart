import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'models/models.dart';
import 'session_store.dart';

final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore());

final sessionProvider = AsyncNotifierProvider<SessionNotifier, Session?>(SessionNotifier.new);

class SessionNotifier extends AsyncNotifier<Session?> {
  @override
  Future<Session?> build() {
    return ref.read(sessionStoreProvider).read();
  }

  Future<void> save(Session session) async {
    await ref.read(sessionStoreProvider).save(session);
    state = AsyncData(session);
  }

  Future<void> clear() async {
    await ref.read(sessionStoreProvider).clear();
    state = const AsyncData(null);
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final store = ref.watch(sessionStoreProvider);
  return ApiClient(
    tokenReader: () async {
      final session = await store.read();
      return session?.token;
    },
    onUnauthorized: () async {
      await ref.read(sessionProvider.notifier).clear();
    },
  );
});
