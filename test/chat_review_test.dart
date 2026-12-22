import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/mock/fixtures/social_fixtures.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/app_config.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/providers/chat_provider.dart';
import 'package:jota_store/core/providers/notifications_provider.dart';
import 'package:jota_store/core/providers/reviews_provider.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/chat/conversation_screen.dart';
import 'package:jota_store/features/chat/domain/models/chat_session_model.dart';
import 'package:jota_store/features/notifications/domain/models/notification_model.dart';
import 'package:jota_store/features/notifications/presentation/screens/notification_history_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _chatId = SocialFixtures.reviewChatId;

class _ReviewAccount extends AuthNotifier {
  _ReviewAccount(Ref ref) : super(ref) {
    state = AuthAuthenticated(roles: ['BUYER'], activeRole: AppRole.buyer);
  }

  @override
  Future<void> checkAuthStatus() async {}
}

class _ReviewChatSessions extends ChatSessionsNotifier {
  _ReviewChatSessions(Ref ref, ChatRole role, bool canReview) : super(ref) {
    state = [byId(_chatId)!.copyWith(myRole: role, canReview: canReview)];
  }
}

Future<SharedPreferences> _setDemo(bool demo) async {
  SharedPreferences.setMockInitialValues({'app_demo_mode': demo});
  final prefs = await SharedPreferences.getInstance();
  AppEnv.load(prefs);
  return prefs;
}

void main() {
  test('parsea los campos de reseña y tolera un detalle anterior', () {
    final eligible = ChatSessionDetailDto.fromJson({'canReview': true});
    expect(eligible.canReview, isTrue);
    expect(eligible.reviewId, isNull);

    final reviewed = ChatSessionDetailDto.fromJson({
      'canReview': false,
      'reviewId': 'review-1',
    });
    expect(reviewed.canReview, isFalse);
    expect(reviewed.reviewId, 'review-1');

    final legacy = ChatSessionDetailDto.fromJson({});
    expect(legacy.canReview, isFalse);
    expect(legacy.reviewId, isNull);
  });

  test('envía al endpoint de chat y vuelve a pedir el detalle', () async {
    await _setDemo(false);
    final requests = <RequestOptions>[];
    String? reviewId;
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests.add(request);
            final isPost = request.method == 'POST';
            if (isPost) reviewId = 'review-1';
            handler.resolve(
              Response(
                requestOptions: request,
                data: isPost
                    ? {'id': reviewId, 'orderId': null}
                    : {'canReview': reviewId == null, 'reviewId': reviewId},
              ),
            );
          },
        ),
      );
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(dio)),
        sessionScopeProvider.overrideWithValue(null),
      ],
    );
    addTearDown(dio.close);
    addTearDown(container.dispose);
    final provider = chatSessionDetailProvider(_chatId);
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    expect((await container.read(provider.future)).canReview, isTrue);
    final result = await container
        .read(reviewsProvider.notifier)
        .createChatReview(_chatId, 5, '  ');
    expect(result, 'review-1');
    final detail = await container.read(provider.future);
    expect(detail.canReview, isFalse);
    expect(detail.reviewId, 'review-1');
    expect(requests.map((request) => (request.method, request.path)), [
      ('GET', '/chat/sessions/$_chatId'),
      ('POST', '/reviews/chat/$_chatId'),
      ('GET', '/chat/sessions/$_chatId'),
    ]);
    expect(requests[1].data, {'rating': 5});
  });

  for (final status in [400, 409]) {
    test(
      'conserva el mensaje de la API al rechazar la reseña con $status',
      () async {
        await _setDemo(false);
        const message = 'Ya dejaste tu reseña';
        final dio = Dio()
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest: (request, handler) {
                expect(request.path, '/reviews/chat/$_chatId');
                expect(request.data, {
                  'rating': 4,
                  'comment': 'Buena atención',
                });
                handler.reject(
                  DioException.badResponse(
                    statusCode: status,
                    requestOptions: request,
                    response: Response(
                      requestOptions: request,
                      statusCode: status,
                      data: {'message': message},
                    ),
                  ),
                );
              },
            ),
          );
        final container = ProviderContainer(
          overrides: [
            apiClientProvider.overrideWithValue(ApiClient(dio)),
            sessionScopeProvider.overrideWithValue(null),
          ],
        );
        addTearDown(dio.close);
        addTearDown(container.dispose);

        await expectLater(
          container
              .read(reviewsProvider.notifier)
              .createChatReview(_chatId, 4, ' Buena atención '),
          throwsA(
            isA<AppException>()
                .having((error) => error.statusCode, 'statusCode', status)
                .having((error) => error.message, 'message', message),
          ),
        );
      },
    );
  }

  for (final (role, eligible) in [
    (ChatRole.buyer, true),
    (ChatRole.buyer, false),
    (ChatRole.seller, true),
  ]) {
    testWidgets('acceso a reseña con rol ${role.name} y canReview=$eligible', (
      tester,
    ) async {
      final prefs = await _setDemo(true);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const ConversationScreen(
              chatId: _chatId,
              shopName: 'TechZone Bolivia',
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith((ref) => _ReviewAccount(ref)),
            sessionScopeProvider.overrideWithValue(null),
            sharedPreferencesProvider.overrideWithValue(prefs),
            appConfigProvider.overrideWith((_) => AppConfigDto.defaults),
            chatSessionsProvider.overrideWith(
              (ref) => _ReviewChatSessions(ref, role, eligible),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final allowed = role == ChatRole.buyer && eligible;
      final action = find.text('Calificar a la tienda');
      expect(
        find.text('Dejar reseña'),
        allowed ? findsOneWidget : findsNothing,
      );
      expect(action, allowed ? findsOneWidget : findsNothing);
      if (allowed) {
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 500);
        await tester.tap(find.byTooltip('5 estrellas'));
        await tester.pump();
        await tester.tap(find.text('Publicar reseña'));
        await tester.pumpAndSettle();
        expect(find.text('Gracias por tu reseña'), findsOneWidget);
        expect(find.text('Ya calificaste esta compra'), findsOneWidget);
        expect(action, findsNothing);
        expect(find.text('Dejar reseña'), findsNothing);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ConversationScreen)),
        );
        final review = container
            .read(sellerReviewsProvider('seller_1'))
            .singleWhere((review) => review.id == 'review-$_chatId');
        expect(review.rating, 5);
        await expectLater(
          container
              .read(reviewsProvider.notifier)
              .createChatReview(_chatId, 4, ''),
          throwsA(
            isA<AppException>().having(
              (error) => error.statusCode,
              'statusCode',
              409,
            ),
          ),
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
    'el historial abre una compra de tipo ORDER con reparto desactivado',
    (tester) async {
      final prefs = await _setDemo(true);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const NotificationHistoryScreen(),
          ),
          GoRoute(
            path: '/chat/conversation/:id',
            builder: (_, state) =>
                Scaffold(body: Text('Chat ${state.pathParameters['id']}')),
          ),
        ],
      );
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          sessionScopeProvider.overrideWithValue(null),
          AppFeatures.deliveryEnabled.overrideWithValue(false),
          AppFeatures.sellerIdentityRequired.overrideWithValue(false),
        ],
      );
      addTearDown(router.dispose);
      addTearDown(container.dispose);
      container
          .read(notificationsProvider.notifier)
          .notify(
            'Compra realizada',
            'Compraste los audífonos en TechZone Bolivia.',
            type: NotificationType.logistics,
            link: '/chat/order-chat',
          );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      final purchase = find.text(
        'Compraste los audífonos en TechZone Bolivia.',
      );
      expect(purchase, findsOneWidget);
      await tester.tap(purchase);
      await tester.pumpAndSettle();
      expect(find.text('Chat order-chat'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
