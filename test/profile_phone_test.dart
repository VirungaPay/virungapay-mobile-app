import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:virungapay/data/api_client.dart';
import 'package:virungapay/data/models/models.dart';
import 'package:virungapay/data/providers.dart';
import 'package:virungapay/data/session_store.dart';
import 'package:virungapay/features/profile/profile_screen.dart';

class _MemorySessionStore extends SessionStore {
  _MemorySessionStore(this._session);

  Session? _session;

  @override
  Future<Session?> read() async => _session;

  @override
  Future<void> save(Session session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient(this.user)
      : super(tokenReader: () async => 'token', dio: Dio(BaseOptions(baseUrl: 'http://localhost/v1')));

  PublicUser user;

  @override
  Future<PublicUser> me() async => user;

  @override
  Future<PublicUser> updatePhone(String phone) async {
    user = user.copyWith(phone: phone);
    return user;
  }
}

PublicUser _tourist({String phone = ''}) {
  return PublicUser(
    id: 'u1',
    role: 'tourist',
    firstName: 'Jim',
    lastName: 'Ntare',
    name: 'Jim Ntare',
    email: 'tourist@virungapay.demo',
    status: 'active',
    kycStatus: 'verified',
    phone: phone,
  );
}

Future<void> _pumpProfile(WidgetTester tester, _FakeApiClient api, {String phone = ''}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionStoreProvider.overrideWithValue(
          _MemorySessionStore(Session(token: 'token', user: _tourist(phone: phone))),
        ),
        apiClientProvider.overrideWithValue(api),
      ],
      child: const MaterialApp(home: Scaffold(body: ProfileScreen())),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('saved phone hides inputs after save', (tester) async {
    final api = _FakeApiClient(_tourist());
    await _pumpProfile(tester, api);

    expect(find.text('Save phone'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '784830602');
    await tester.tap(find.text('Save phone'));
    await tester.pumpAndSettle();

    expect(find.text('Save phone'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('+256784830602'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Role'), findsNothing);
    expect(find.text('TOURIST'), findsOneWidget);
  });

  testWidgets('loaded phone shows the saved number until Edit', (tester) async {
    final api = _FakeApiClient(_tourist(phone: '+256784830602'));
    await _pumpProfile(tester, api, phone: '+256784830602');

    expect(find.text('+256784830602'), findsOneWidget);
    expect(find.text('Save phone'), findsNothing);
    expect(find.text('Role'), findsNothing);
    expect(find.text('TOURIST'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pump();
    expect(find.text('Save phone'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });
}
