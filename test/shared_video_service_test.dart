import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/features/videos/application/shared_video_service.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  const channel = MethodChannel('jast/shared_video');
  const codec = StandardMethodCodec();
  const path = '/data/user/0/devdrez.jota_store/cache/shared_video/video.mp4';

  late SharedVideoService service;
  late AuthState auth;
  late bool hasStore;
  late bool ready;
  late String? initial;
  late List<String> events;

  Future<void> receive(String path) async {
    final response = Completer<void>();
    await messenger.handlePlatformMessage(
      channel.name,
      codec.encodeMethodCall(MethodCall('received', path)),
      (_) => response.complete(),
    );
    await response.future;
  }

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    auth = AuthAuthenticated(roles: ['SELLER']);
    hasStore = true;
    ready = true;
    initial = null;
    events = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'takeInitial');
      return initial;
    });
    service = SharedVideoService(
      auth: () => auth,
      hasStore: (_) => hasStore,
      isReady: () => ready,
      login: () => events.add('login'),
      showNoStore: () => events.add('sin tienda'),
      openUpload: (video) async => events.add(video.path),
    );
  });

  tearDown(() {
    service.dispose();
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'espera a la sesión y al navegador durante el arranque en frío',
    () async {
      initial = path;
      ready = false;
      auth = AuthLoading();
      await service.start();
      expect(events, isEmpty);

      ready = true;
      service.resume();
      expect(events, isEmpty);

      auth = AuthAuthenticated(roles: ['SELLER']);
      service.resume();
      expect(events, [path]);
    },
  );

  test('recibe un video con la app abierta', () async {
    await service.start();
    await receive(path);
    expect(events, [path]);
  });

  test('pide iniciar sesión y conserva el video hasta entrar', () async {
    auth = AuthUnauthenticated();
    await service.start();
    await receive(path);
    expect(events, ['login']);

    auth = AuthTwoFactorRequired(tempToken: 'temporal', phone: '70000000');
    service.resume();
    expect(events, ['login']);

    auth = AuthAuthenticated(roles: ['SELLER']);
    service.resume();
    expect(events, ['login', path]);
  });

  test('avisa cuando la sesión carece de tienda', () async {
    auth = AuthAuthenticated(roles: ['BUYER']);
    hasStore = false;
    await service.start();
    await receive(path);
    expect(events, ['sin tienda']);
  });

  test('abre una sola vez la misma copia recibida por el canal', () async {
    initial = path;
    await service.start();
    await receive(path);
    await receive(path);
    expect(events, [path]);
  });

  test('descarta el pendiente al cancelar el inicio de sesión', () async {
    auth = AuthUnauthenticated();
    await service.start();
    await receive(path);
    service.cancelLogin();
    auth = AuthAuthenticated(roles: ['SELLER']);
    service.resume();
    expect(events, ['login']);
  });

  test('tolera que el canal no esté registrado', () async {
    messenger.setMockMethodCallHandler(channel, null);
    await service.start();
    expect(events, isEmpty);
  });
}
