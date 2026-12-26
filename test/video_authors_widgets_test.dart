import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/router/app_router.dart';
import 'package:jota_store/core/widgets/app_network_image.dart';
import 'package:jota_store/features/admin/presentation/screens/admin_videos_screen.dart';
import 'package:jota_store/features/lives/presentation/widgets/follow_button.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_like_icon.dart';
import 'package:jota_store/features/videos/application/shared_video_service.dart';
import 'package:jota_store/features/videos/application/video_uploader.dart';
import 'package:jota_store/features/videos/application/videos_providers.dart';
import 'package:jota_store/features/videos/data/video_models.dart';
import 'package:jota_store/features/videos/data/videos_repository.dart';
import 'package:jota_store/features/videos/presentation/my_videos_screen.dart';
import 'package:jota_store/features/videos/presentation/video_player_screen.dart';
import 'package:jota_store/features/videos/presentation/video_upload_sheet.dart';
import 'package:video_player/video_player.dart';

class _Buyer extends AuthNotifier {
  _Buyer(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['BUYER']);
  }
}

class _Guest extends AuthNotifier {
  _Guest(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

class _SharedFileUploader extends VideoUploader {
  _SharedFileUploader(VideosRepository repository, Dio dio) : super(repository, dio);

  @override
  Future<SelectedVideo> inspectSharedFile(String path, VideoLimits limits) async =>
      throw ValidationException('Archivo de prueba');
}

StoreVideo _video(VideoAuthorType type) => StoreVideo.fromJson({
  'id': type.name,
  'status': 'READY',
  'authorType': type.apiValue,
  'author': {
    'name': switch (type) {
      VideoAuthorType.seller => 'Tienda de prueba',
      VideoAuthorType.buyer => 'Compradora de prueba',
      VideoAuthorType.admin => 'Jast',
    },
    'userId': type == VideoAuthorType.admin ? null : 'autor',
  },
  if (type == VideoAuthorType.seller) 'seller': {'id': 'tienda'},
});

class _LikeRepository extends MockVideosRepository {
  final changes = <bool>[];

  @override
  Future<({bool liked, int likesCount})> setLike(String id, bool liked) async {
    changes.add(liked);
    return (liked: liked, likesCount: liked ? 1 : 0);
  }
}

void main() {
  testWidgets('la foto y el nombre abren el destino de la tienda o el comprador', (tester) async {
    for (final type in VideoAuthorType.values) {
      final router = GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: VideoAuthorHeader(video: _video(type))),
        ),
        GoRoute(path: '/store-profile/:id', builder: (_, _) => const Scaffold(body: Text('Perfil de tienda'))),
        GoRoute(path: '/videos/author/:userId', builder: (_, _) => const Scaffold(body: Text('Perfil de comprador'))),
      ]);
      await tester.pumpWidget(ProviderScope(
        overrides: [authProvider.overrideWith(_Guest.new)],
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
      if (type == VideoAuthorType.admin) {
        await tester.tap(find.text('Jast oficial'));
        await tester.tap(find.byType(Image));
        await tester.pumpAndSettle();
        expect(router.canPop(), isFalse);
      } else {
        final seller = type == VideoAuthorType.seller;
        final name = seller ? 'Tienda de prueba' : 'Compradora de prueba';
        for (final target in [find.text(name), find.byType(AppNetworkImage)]) {
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(find.text(seller ? 'Perfil de tienda' : 'Perfil de comprador'), findsOneWidget);
          router.pop();
          await tester.pumpAndSettle();
        }
        expect(find.byType(FollowButton), seller ? findsOneWidget : findsNothing);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
    }
  });

  testWidgets('el doble toque muestra la Cantuta sin quitar el me gusta y el toque simple pausa', (tester) async {
    final repository = _LikeRepository();
    final controller = VideoPlayerController.networkUrl(Uri.parse('https://example.test/video.mp4'));
    controller.value = const VideoPlayerValue(
      duration: Duration(seconds: 10),
      size: Size(360, 640),
      isInitialized: true,
    );
    addTearDown(controller.dispose);
    final reduced = ValueNotifier(false);
    addTearDown(reduced.dispose);
    var singles = 0;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_Buyer.new),
        publicVideosRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        builder: (context, child) => ValueListenableBuilder<bool>(
          valueListenable: reduced,
          child: child,
          builder: (context, disabled, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: disabled),
            child: child!,
          ),
        ),
        home: Scaffold(body: VideoPlaybackPage(
          video: _video(VideoAuthorType.buyer),
          controller: controller,
          ready: Future<void>.value(),
          controllerError: false,
          paused: false,
          onTap: () => singles++,
          onRetry: () {},
        )),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(LiveLikeIcon), findsWidgets);
    expect(find.byTooltip('Reportar'), findsNothing);
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    expect(find.text('Reportar'), findsOneWidget);
    expect(find.text('Bloquear usuario'), findsOneWidget);
    Navigator.of(tester.element(find.text('Reportar'))).pop();
    await tester.pumpAndSettle();

    const touch = Offset(210, 180);
    final flower = find.byWidgetPredicate((widget) => widget is LiveLikeFlower && widget.size == 64);
    for (final disableAnimations in [false, true]) {
      reduced.value = disableAnimations;
      await tester.pump();
      await tester.tapAt(touch);
      await tester.pump(const Duration(milliseconds: 90));
      await tester.tapAt(touch);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      expect(tester.getCenter(flower), touch);
      final fade = tester.widget<Opacity>(find.ancestor(of: flower, matching: find.byType(Opacity)).first);
      expect(fade.child, disableAnimations ? isA<LiveLikeFlower>() : isA<Transform>());
      expect(find.byTooltip('Quitar me gusta'), findsOneWidget);
      expect(repository.changes, [true]);
      expect(singles, 0);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pump();
      expect(flower, findsNothing);
    }

    await tester.tapAt(touch);
    await tester.pump(const Duration(milliseconds: 350));
    expect(singles, 1);
    await tester.tap(find.byTooltip('Quitar me gusta'));
    await tester.pumpAndSettle();
    expect(repository.changes, [true, false]);
    expect(find.byType(LiveLikeIcon), findsWidgets);
  });

  testWidgets('El overlay permite seguir a tiendas y compradores', (
    tester,
  ) async {
    for (final type in VideoAuthorType.values) {
      await tester.pumpWidget(ProviderScope(
        overrides: [authProvider.overrideWith(_Guest.new)],
        child: MaterialApp(
          home: Scaffold(body: VideoAuthorHeader(video: _video(type))),
        ),
      ));
      expect(find.byType(FollowButton), type == VideoAuthorType.seller
          ? findsOneWidget
          : findsNothing);
      expect(find.byType(PersonFollowButton), type == VideoAuthorType.buyer
          ? findsOneWidget
          : findsNothing);
      switch (type) {
        case VideoAuthorType.seller:
          expect(find.text('Tienda de prueba'), findsOneWidget);
        case VideoAuthorType.buyer:
          expect(find.text('Compradora de prueba'), findsOneWidget);
          expect(find.text('Comprador'), findsOneWidget);
        case VideoAuthorType.admin:
          expect(find.text('Jast oficial'), findsOneWidget);
          expect(find.byIcon(Icons.verified), findsOneWidget);
      }
    }
  });

  testWidgets('Comprador y cuenta oficial suben sin Producto ni Negocio', (
    tester,
  ) async {
    final repository = MockVideosRepository(buyer: true);
    for (final official in [false, true]) {
      await tester.pumpWidget(ProviderScope(
        overrides: [videosRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          home: Scaffold(body: VideoUploadSheet(official: official)),
        ),
      ));
      await tester.pumpAndSettle();
      final duration = official ? '3 minutos' : '1 minuto';
      expect(find.text('Elige un video de hasta $duration.'), findsOneWidget);
      expect(find.text('Producto (opcional)'), findsNothing);
      expect(find.text('Negocio (opcional)'), findsNothing);
    }
  });

  testWidgets('La ruta de Mis videos acepta una sesión sin tienda', (tester) async {
    final repository = MockVideosRepository(buyer: true);
    await repository.reserve();
    await repository.reserve();
    final dio = Dio();
    addTearDown(dio.close);
    final container = ProviderContainer(overrides: [
      authProvider.overrideWith(_Buyer.new),
      videoUploaderProvider.overrideWithValue(_SharedFileUploader(repository, dio)),
      videosRepositoryProvider.overrideWithValue(repository),
      AppFeatures.sellerIdentityRequired.overrideWithValue(false),
      AppFeatures.deliveryEnabled.overrideWithValue(false),
    ]);
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    final sharedVideo = SharedVideo('compartido.mp4');
    router.go('/store/videos', extra: sharedVideo);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/store/videos');
    expect(tester.widget<MyVideosScreen>(find.byType(MyVideosScreen)).sharedVideo,
        same(sharedVideo));
    expect(find.byType(VideoUploadSheet), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('2 de 3'), findsOneWidget);
    expect(find.textContaining('7 días'), findsOneWidget);
  });

  testWidgets('El panel separa los videos oficiales y borra con confirmación', (
    tester,
  ) async {
    final repository = MockVideosRepository(buyer: true);
    final buyer = await repository.reserve(caption: 'Video de comprador');
    final official = await repository.adminReserve(caption: 'Video oficial');
    await tester.pumpWidget(ProviderScope(
      overrides: [videosRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(home: AdminVideosScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Video oficial'), findsOneWidget);
    expect(find.text('Video de comprador'), findsNothing);
    expect(find.text('Subir video'), findsOneWidget);
    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();
    expect(find.text('Video oficial'), findsOneWidget);
    expect(find.text('Video de comprador'), findsOneWidget);

    final row = find.ancestor(
      of: find.text('Video de comprador'),
      matching: find.byType(ListTile),
    );
    await tester.tap(find.descendant(of: row, matching: find.byTooltip('Borrar video')));
    await tester.pumpAndSettle();
    expect(find.text('¿Borrar video?'), findsOneWidget);
    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();

    final remaining = (await repository.adminList()).items.map((video) => video.id);
    expect(remaining, contains(official.videoId));
    expect(remaining, isNot(contains(buyer.videoId)));
    expect(find.text('Video de comprador'), findsNothing);
  });
}
