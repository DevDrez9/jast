import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/providers/share_provider.dart';
import 'package:jota_store/core/router/app_router.dart';
import 'package:jota_store/core/router/video_links.dart';
import 'package:jota_store/core/widgets/share_store_sheet.dart';
import 'package:jota_store/features/videos/application/videos_providers.dart';
import 'package:jota_store/features/videos/data/videos_repository.dart';
import 'package:jota_store/features/videos/presentation/video_author_profile_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';

const _userId = MockVideosRepository.demoUserId;
const _name = 'Rosario Mamani';
const _userTemplate = 'https://api.buyjastsell.app/u/{userId}';
const _profileLink = 'https://api.buyjastsell.app/u/$_userId';
const _storeTemplate = 'https://api.buyjastsell.app/t/{sellerId}';

class _Auth extends AuthNotifier {
  _Auth(super.ref, this.signedIn);

  final bool signedIn;

  @override
  Future<void> checkAuthStatus() async {
    state = signedIn
        ? AuthAuthenticated(roles: ['BUYER'])
        : AuthUnauthenticated();
  }
}

Future<GoRouter> _openApp(
  WidgetTester tester,
  String initialLocation, {
  String? userTemplate = _userTemplate,
  bool signedIn = false,
}) async {
  final dispatcher = tester.binding.platformDispatcher;
  dispatcher.defaultRouteNameTestValue = initialLocation;
  addTearDown(dispatcher.clearDefaultRouteNameTestValue);
  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith((ref) => _Auth(ref, signedIn)),
      sessionScopeProvider.overrideWithValue(signedIn ? _userId : null),
      publicVideosRepositoryProvider.overrideWithValue(
        MockVideosRepository(buyer: true, buyerName: _name),
      ),
      shareConfigProvider.overrideWith(
        (ref) async => ShareConfigDto(
          enabled: true,
          userUrlTemplate: userTemplate,
          iosAppIds: [],
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  final router = container.read(routerProvider);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

List<String> _captureShareTexts(WidgetTester tester) {
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  final messenger = tester.binding.defaultBinaryMessenger;
  final texts = <String>[];
  messenger.setMockMethodCallHandler(channel, (call) async {
    texts.add((call.arguments as Map)['text'] as String);
    return '';
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return texts;
}

void main() {
  test('codifica el ID al aplicar la plantilla del perfil', () async {
    final config = ShareConfigDto.fromJson({
      'enabled': true,
      'userUrlTemplate': _userTemplate,
    });
    final container = ProviderContainer(
      overrides: [shareConfigProvider.overrideWith((ref) async => config)],
    );
    addTearDown(container.dispose);
    await container.read(shareConfigProvider.future);

    expect(
      container.read(
        shareLinkProvider((productId: null, sellerId: null, userId: 'a/b c')),
      ),
      'https://api.buyjastsell.app/u/a%2Fb%20c',
    );
  });

  testWidgets('oculta Compartir perfil si falta la plantilla', (tester) async {
    await _openApp(tester, videoAuthorLocation(_userId), userTemplate: null);

    expect(find.text(_name), findsOneWidget);
    expect(find.byTooltip('Compartir perfil'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Compartir perfil propio abre la hoja con QR y enlace', (
    tester,
  ) async {
    final shareTexts = _captureShareTexts(tester);
    await _openApp(tester, videoAuthorLocation(_userId), signedIn: true);

    await tester.tap(find.byTooltip('Compartir perfil'));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      _profileLink,
    );
    await tester.tap(find.text('Compartir'));
    await tester.pumpAndSettle();
    expect(shareTexts, ['Mira los videos de $_name en Jast: $_profileLink']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final location in [
    '/u/$_userId',
    'jast://open/u/$_userId',
    _profileLink,
  ]) {
    testWidgets('abre el perfil sin sesión desde $location al iniciar', (
      tester,
    ) async {
      await _openApp(tester, location);

      final screen = find.byType(VideoAuthorProfileScreen);
      expect(tester.widget<VideoAuthorProfileScreen>(screen).userId, _userId);
      expect(find.byTooltip('Compartir perfil'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final location in ['jast://open/u/$_userId', _profileLink]) {
    testWidgets('abre el perfil desde $location con la app abierta', (
      tester,
    ) async {
      const initialLocation = '/auth/forgot-password';
      final router = await _openApp(tester, initialLocation);

      expect(await tester.binding.handlePushRoute(location), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(VideoAuthorProfileScreen), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, initialLocation);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  test('valida los enlaces de perfil igual que los de video', () {
    expect(
      videoDeepLinkLocation(Uri.parse('jast://open/u/a%2Fb%20c')),
      '/videos/author/a%2Fb%20c',
    );
    for (final location in [
      'jast://other/u/abc',
      'http://api.buyjastsell.app/u/abc',
      '/u/',
      '/u/abc/extra',
    ]) {
      expect(videoDeepLinkLocation(Uri.parse(location)), isNull);
    }
  });

  testWidgets('la hoja de tienda conserva sus textos', (tester) async {
    final shareTexts = _captureShareTexts(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          shareConfigProvider.overrideWith(
            (ref) async => const ShareConfigDto(
              enabled: true,
              storeUrlTemplate: _storeTemplate,
              iosAppIds: [],
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                final config = ref.watch(shareConfigProvider);
                return TextButton(
                  onPressed: config.isLoading
                      ? null
                      : () => showShareStoreSheet(
                          context,
                          ref,
                          sellerId: 'abc',
                          storeName: 'Librería Illimani',
                        ),
                  child: const Text('Abrir hoja'),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir hoja'));
    await tester.pumpAndSettle();

    expect(find.text('Librería Illimani'), findsOneWidget);
    expect(find.text('Copiar enlace'), findsOneWidget);
    expect(find.text('Guardar QR'), findsOneWidget);
    await tester.tap(find.text('Compartir'));
    await tester.pumpAndSettle();
    expect(shareTexts, [
      'Mira la tienda Librería Illimani en Jast: https://api.buyjastsell.app/t/abc',
    ]);
  });
}
