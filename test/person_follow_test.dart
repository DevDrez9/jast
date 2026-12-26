import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/live_programming.dart';
import 'package:jota_store/core/theme/app_colors.dart';
import 'package:jota_store/core/theme/app_theme.dart';
import 'package:jota_store/features/lives/application/feed_providers.dart';
import 'package:jota_store/features/lives/application/live_discovery.dart';
import 'package:jota_store/features/lives/data/feed_models.dart';
import 'package:jota_store/features/lives/presentation/widgets/follow_button.dart';
import 'package:jota_store/features/videos/data/videos_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Buyer extends AuthNotifier {
  _Buyer(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['BUYER']);
  }
}

Future<void> _setDemo(bool enabled) async {
  SharedPreferences.setMockInitialValues({'app_demo_mode': enabled});
  AppEnv.load(await SharedPreferences.getInstance());
}

void main() {
  testWidgets('comparte el estado optimista, restaura al fallar y actualiza Siguiendo', (tester) async {
    final wasMock = AppEnv.useMock;
    await _setDemo(true);
    addTearDown(() => _setDemo(wasMock));
    const id = MockVideosRepository.demoBuyerId;
    const button = PersonFollowButton(userId: id, initialStatus: FollowStatusDto(false, null), compact: true);
    var response = Completer<FollowStatusDto>();
    late ProviderContainer container;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_Buyer.new),
        followingLivesProvider.overrideWith((ref) async => []),
        personFollowMutationProvider.overrideWithValue((id, next) => response.future),
      ],
      child: MaterialApp(home: Scaffold(body: Builder(builder: (context) {
        container = ProviderScope.containerOf(context);
        return const Column(children: [
          button,
          PersonFollowButton(userId: id, initialStatus: FollowStatusDto(false, 8), showCount: true),
        ]);
      }))),
    ));
    final provider = feedPaginationProvider(FeedTab.following);
    final subscription = container.listen(provider, (_, _) {});
    Future<List<String>> loadFollowedAuthors() async {
      final pagination = container.read(provider);
      // Es lo que hace tocar la pestaña; seguir por sí solo no rehace la lista.
      await pagination.refresh();
      return pagination.items.whereType<FeedVideo>().map((item) => item.video.author.userId!).toList();
    }

    expect(await loadFollowedAuthors(), isNot(contains(id)));
    await tester.tap(find.text('Seguir').last);
    await tester.pump();
    expect(find.text('Siguiendo'), findsNWidgets(2));
    expect(find.text('9 seguidores'), findsOneWidget);
    expect(tester.widgetList<OutlinedButton>(find.byType(OutlinedButton)).every((button) => button.onPressed == null), isTrue);
    response.completeError(ValidationException('No se pudo seguir.'));
    await tester.pumpAndSettle();
    expect(find.text('Seguir'), findsNWidgets(2));
    expect(find.text('8 seguidores'), findsOneWidget);

    response = Completer<FollowStatusDto>();
    await tester.tap(find.text('Seguir').first);
    response.complete(const FollowStatusDto(true, 9));
    await tester.pumpAndSettle();
    expect(await loadFollowedAuthors(), contains(id));

    response = Completer<FollowStatusDto>();
    await tester.tap(find.text('Siguiendo').first);
    response.complete(const FollowStatusDto(false, 8));
    await tester.pumpAndSettle();
    expect(await loadFollowedAuthors(), isNot(contains(id)));
    subscription.close();
  });

  testWidgets('el texto compacto se lee sobre fondo oscuro y claro', (tester) async {
    for (final onDark in [true, false]) {
      await tester.pumpWidget(ProviderScope(
        overrides: [authProvider.overrideWith(_Buyer.new)],
        child: MaterialApp(theme: AppTheme.lightTheme, home: Scaffold(body: PersonFollowButton(
          userId: 'otra-persona', initialStatus: const FollowStatusDto(false, null), compact: true, onDark: onDark,
        ))),
      ));
      await tester.pump();
      expect(tester.widget<Text>(find.text('Seguir')).style?.color, onDark ? AppColors.textInverse : AppColors.primary);
    }
  });

  test('usa POST y DELETE de personas y lee el contador confirmado', () async {
    final wasMock = AppEnv.useMock;
    await _setDemo(false);
    addTearDown(() => _setDemo(wasMock));
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    addTearDown(dio.close);
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      final following = request.method == 'POST';
      handler.resolve(Response(requestOptions: request, data: {
        'isFollowing': following,
        'followersCount': following ? 12 : 11,
      }));
    }));
    final container = ProviderContainer(overrides: [apiClientProvider.overrideWithValue(ApiClient(dio))]);
    addTearDown(container.dispose);
    final mutate = container.read(personFollowMutationProvider);
    final followed = await mutate('ana/1', const FollowStatusDto(true, null));
    final unfollowed = await mutate('ana/1', const FollowStatusDto(false, null));
    expect(requests.map((request) => request.path), ['/users/ana%2F1/follow', '/users/ana%2F1/follow']);
    expect(requests.map((request) => request.method), ['POST', 'DELETE']);
    expect(followed.isFollowing, isTrue);
    expect(followed.followersCount, 12);
    expect(unfollowed.isFollowing, isFalse);
    expect(unfollowed.followersCount, 11);
  });
}
