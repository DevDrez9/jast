import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/mock/fixtures/social_fixtures.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/providers/chat_provider.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/chat/conversation_screen.dart';
import 'package:jota_store/features/chat/domain/models/chat_session_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StoreAccount extends AuthNotifier {
  _StoreAccount(Ref ref, AppRole role) : super(ref) {
    state = AuthAuthenticated(
      roles: ['BUYER', role == AppRole.seller ? 'SELLER' : 'STORE_MANAGER'],
      activeRole: role,
    );
  }

  @override
  Future<void> checkAuthStatus() async {}
}

void main() {
  for (final role in [AppRole.seller, AppRole.storeManager]) {
    late ProviderContainer container;
    late List<RequestOptions> requests;

    group(role.name, () {
      setUp(() async {
        SharedPreferences.setMockInitialValues({'app_demo_mode': false});
        AppEnv.load(await SharedPreferences.getInstance());
        requests = [];
        final session = SocialFixtures.chatSessions.first;
        final dio = Dio()
          ..interceptors.add(InterceptorsWrapper(
            onRequest: (request, handler) {
              requests.add(request);
              final response = switch (request.method) {
                'POST' => session,
                _ => request.queryParameters['role'] == 'buyer' ? [session] : [],
              };
              handler.resolve(Response(requestOptions: request, data: response));
            },
          ));
        container = ProviderContainer(overrides: [
          authProvider.overrideWith((ref) => _StoreAccount(ref, role)),
          sessionScopeProvider.overrideWithValue(null),
          apiClientProvider.overrideWithValue(ApiClient(dio)),
        ]);
        addTearDown(dio.close);
        addTearDown(container.dispose);
      });

      test('abre por producto como comprador y aparece en la bandeja', () async {
        final result = await container.read(chatSessionsProvider.notifier).open(
          counterpartId: 'seller_1',
          counterpartName: 'TechZone Bolivia',
          productId: 'p1',
        );
        expect(result, (id: 'chat_1', error: null));
        final post = requests.singleWhere((request) => request.method == 'POST');
        expect(post.path, '/chat/sessions');
        expect(post.data, {'productId': 'p1'});
        expect(
          requests.where((request) => request.method == 'GET')
              .map((request) => request.queryParameters['role']),
          ['buyer', 'seller'],
        );
        final chat = container.read(modeChatsProvider).single;
        expect(chat.id, result.id);
        expect(chat.myRole, ChatRole.buyer);
      });

      test('sin producto ni venta conserva el mensaje y no llama a la API', () async {
        final result = await container.read(chatSessionsProvider.notifier).open(
          counterpartId: 'seller_1',
          counterpartName: 'TechZone Bolivia',
        );
        expect(result, (
          id: null,
          error: 'Escríbele al comprador desde el detalle de la venta',
        ));
        expect(requests, isEmpty);
      });

      test('desde el detalle de venta conserva el flujo por orden', () async {
        final result = await container.read(chatSessionsProvider.notifier).open(
          counterpartId: 'buyer_1',
          counterpartName: 'Comprador',
          orderId: 'order_1',
          productId: 'p1',
        );
        expect(result.id, 'chat_1');
        final post = requests.singleWhere((request) => request.method == 'POST');
        expect(post.data, {'orderId': 'order_1'});
      });
    });
  }

  testWidgets('una sesión de comprador oculta las acciones de tienda', (tester) async {
    SharedPreferences.setMockInitialValues({'app_demo_mode': true});
    final prefs = await SharedPreferences.getInstance();
    AppEnv.load(prefs);
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const ConversationScreen(
          chatId: 'chat_1',
          shopName: 'TechZone Bolivia',
        ),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => _StoreAccount(ref, AppRole.seller)),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(ConversationScreen), findsOneWidget);
    expect(find.text('Enviar QR'), findsNothing);
    expect(find.text('Marcar como pagado'), findsNothing);
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    expect(find.text('Ver tienda'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
