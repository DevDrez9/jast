import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/mock/fixtures/social_fixtures.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/providers/chat_provider.dart';
import 'package:jota_store/features/chat/chat_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Account extends AuthNotifier {
  _Account(Ref ref, List<String> roles) : super(ref) {
    state = AuthAuthenticated(roles: roles, activeRole: AppRole.buyer);
  }

  @override
  Future<void> checkAuthStatus() async {}
}

void main() {
  late bool fail;
  late ProviderContainer container;

  Future<void> open(WidgetTester tester, List<String> roles) async {
    SharedPreferences.setMockInitialValues({'app_demo_mode': false});
    AppEnv.load(await SharedPreferences.getInstance());
    final session = {
      ...SocialFixtures.chatSessions.first,
      'myRole': 'seller',
      'stage': 'CONSULTA_NUEVA',
      'unreadCount': 2,
      'archived': false,
    };
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
        if (fail) {
          handler.reject(DioException(requestOptions: request, type: DioExceptionType.connectionError));
          return;
        }
        handler.resolve(Response(
          requestOptions: request,
          data: request.queryParameters['role'] == 'seller' ? [session] : [],
        ));
      }));
    container = ProviderContainer(retry: (_, _) => null, overrides: [
      authProvider.overrideWith((ref) => _Account(ref, roles)),
      sessionScopeProvider.overrideWithValue(null),
      apiClientProvider.overrideWithValue(ApiClient(dio)),
    ]);
    addTearDown(dio.close);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: ChatScreen()),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  setUp(() => fail = false);

  testWidgets('comprando, avisa de los chats de la tienda y lleva a ellos', (tester) async {
    await open(tester, ['BUYER', 'SELLER']);

    expect(find.text('Mensajes de tu tienda'), findsOneWidget);
    expect(find.text('Tienes 1 chat sin leer'), findsOneWidget);
    expect(find.byType(ChatTile), findsNothing);
    expect(container.read(unreadChatsProvider), 1);

    await tester.tap(find.text('Mensajes de tu tienda'));
    await tester.pump();
    expect(find.text('Mensajes de tu tienda'), findsNothing);
    expect(find.byType(ChatTile), findsOneWidget);
    expect(container.read(unreadChatsProvider), 1);
  });

  testWidgets('quien solo compra no ve el aviso', (tester) async {
    await open(tester, ['BUYER']);
    expect(find.text('Mensajes de tu tienda'), findsNothing);
    expect(find.text('Sin conversaciones nuevas'), findsOneWidget);
  });

  testWidgets('si falla la carga muestra el error y Reintentar la recupera', (tester) async {
    fail = true;
    await open(tester, ['BUYER', 'SELLER']);
    expect(find.text('Sin conversaciones nuevas'), findsNothing);
    expect(find.text('Reintentar'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Reintentar'), findsNothing);
    expect(find.text('Mensajes de tu tienda'), findsOneWidget);
  });
}
