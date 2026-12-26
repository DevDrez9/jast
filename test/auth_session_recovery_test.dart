import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/constants/app_constants.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/storage/secure_storage_service.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/auth/data/auth_repository.dart';
import 'package:jota_store/features/auth/data/me_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _profile(String name, {String id = 'cuenta-1'}) => {
  'id': id,
  'displayName': name,
  'status': 'ACTIVE',
  'roles': ['BUYER', 'ADMIN'],
  'extraDelServidor': {'valor': 1},
};

class _Repository extends AuthRepository {
  _Repository() : super(ApiClient(Dio()));

  final requests = <Completer<MeProfile>>[];
  final tokens = <String?>[];

  @override
  Future<MeProfile> me({String? sessionCheckToken, bool Function()? isSessionCheckCurrent}) {
    tokens.add(sessionCheckToken);
    final request = Completer<MeProfile>();
    requests.add(request);
    return request.future;
  }

  @override
  Future<LoginResult> login({required String phone, required String password}) async =>
      const LoginResult.session('token-2');

  void offline() => requests.last.completeError(NetworkException('Revisa tu internet.'));
  void respond(String name, {String id = 'cuenta-1'}) =>
      requests.last.complete(MeProfile.fromJson(_profile(name, id: id)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late SecureStorageService storage;
  late _Repository repo;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final demo = AppEnv.isDemo;
    await AppEnv.save(prefs, demo: false);
    addTearDown(() => AppEnv.save(prefs, demo: demo));
    addTearDown(Session.clear);
    repo = _Repository();
  });

  AuthNotifier open({String? cached}) {
    FlutterSecureStorage.setMockInitialValues({
      AppConstants.keyJwtToken: 'token-1',
      if (cached != null) AppConstants.keyCachedMe: cached,
    });
    storage = SecureStorageService(const FlutterSecureStorage());
    container = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      secureStorageServiceProvider.overrideWithValue(storage),
      sharedPreferencesProvider.overrideWithValue(prefs),
    ]);
    addTearDown(container.dispose);
    return container.read(authProvider.notifier);
  }

  AuthState auth() => container.read(authProvider);
  String cachedProfile() => jsonEncode(_profile('Guardado'));

  testWidgets('Usa el perfil guardado y conserva el modo al recuperar el perfil fresco', (tester) async {
    final notifier = open(cached: cachedProfile());
    await tester.pump();
    repo.offline();
    await tester.pump();
    expect((auth() as AuthAuthenticated).name, 'Guardado');
    notifier.setRole(AppRole.admin);
    await tester.pump(const Duration(seconds: 3));
    expect(repo.tokens, ['token-1', 'token-1']);
    expect(auth(), isA<AuthAuthenticated>());
    repo.respond('Fresco');
    await tester.pump();
    final profile = auth() as AuthAuthenticated;
    expect(profile.name, 'Fresco');
    expect(profile.activeRole, AppRole.admin);
    expect(jsonDecode((await storage.getCachedMe())!), _profile('Fresco'));
    await tester.pump(const Duration(seconds: 30));
    expect(repo.requests, hasLength(2));
  });

  testWidgets('Sin perfil, se recupera solo y aumenta la espera hasta 30 segundos', (tester) async {
    open();
    await tester.pump();
    for (final (index, seconds) in [3, 6, 12, 24, 30, 30].indexed) {
      repo.offline();
      await tester.pump();
      expect(auth(), isA<AuthError>());
      await tester.pump(Duration(milliseconds: seconds * 1000 - 1));
      expect(repo.requests, hasLength(index + 1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(repo.requests, hasLength(index + 2));
      expect(auth(), isA<AuthError>());
    }
    repo.respond('Recuperado');
    await tester.pump();
    expect((auth() as AuthAuthenticated).name, 'Recuperado');
  });

  for (final retry in [false, true]) {
    testWidgets('Un 401 ${retry ? 'en el reintento' : 'al abrir'} borra token y perfil', (tester) async {
      open(cached: cachedProfile());
      await tester.pump();
      if (retry) {
        repo.offline();
        await tester.pump();
        expect(auth(), isA<AuthAuthenticated>());
        await tester.pump(const Duration(seconds: 3));
      }
      repo.requests.last.completeError(AuthException('Tu sesión expiró.', statusCode: 401));
      await tester.pump();
      expect(auth(), isA<AuthUnauthenticated>());
      expect(await storage.getToken(), isNull);
      expect(await storage.getCachedMe(), isNull);
      await tester.pump(const Duration(seconds: 31));
      expect(repo.requests, hasLength(retry ? 2 : 1));
    });
  }

  testWidgets('Un 403 no restaura el perfil ni programa reintentos', (tester) async {
    open(cached: cachedProfile());
    await tester.pump();
    repo.requests.single.completeError(AuthException('Tu cuenta está suspendida.', statusCode: 403));
    await tester.pump(const Duration(seconds: 31));
    expect(auth(), isA<AuthError>());
    expect(Session.userId, isNull);
    expect(await storage.getToken(), 'token-1');
    expect(repo.requests, hasLength(1));
  });

  for (final error in [ThrottlingException('Intenta de nuevo.'), ServerException('Intenta de nuevo.', statusCode: 503), TimeoutException('Se agotó el tiempo.')]) {
    testWidgets('Recupera la sesión después de ${error is AppException ? error.statusCode : 'un timeout'}', (tester) async {
      open(cached: cachedProfile());
      await tester.pump();
      repo.requests.single.completeError(error);
      await tester.pump();
      expect((auth() as AuthAuthenticated).name, 'Guardado');
      await tester.pump(const Duration(seconds: 3));
      repo.respond('Fresco');
      await tester.pump();
      expect((auth() as AuthAuthenticated).name, 'Fresco');
    });
  }

  testWidgets('A los seis segundos usa el perfil guardado y conserva la petición', (tester) async {
    open(cached: cachedProfile());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 5999));
    expect(auth(), isA<AuthLoading>());
    await tester.pump(const Duration(milliseconds: 1));
    expect((auth() as AuthAuthenticated).name, 'Guardado');
    expect(repo.requests, hasLength(1));
    repo.respond('Fresco');
    await tester.pump();
    expect((auth() as AuthAuthenticated).name, 'Fresco');
  });

  testWidgets('Cerrar sesión durante el reintento descarta la respuesta pendiente', (tester) async {
    final notifier = open(cached: cachedProfile());
    await tester.pump();
    repo.offline();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    final retry = repo.requests.last;
    await notifier.logout();
    retry.complete(MeProfile.fromJson(_profile('Tardío')));
    await tester.pump(const Duration(seconds: 31));
    expect(auth(), isNot(isA<AuthAuthenticated>()));
    expect(Session.userId, isNull);
    expect(await storage.getToken(), isNull);
    expect(await storage.getCachedMe(), isNull);
    expect(repo.requests, hasLength(2));
  });

  testWidgets('Entrar con otra cuenta descarta la respuesta del token anterior', (tester) async {
    final notifier = open(cached: cachedProfile());
    await tester.pump();
    repo.offline();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    final retry = repo.requests.last;
    final login = notifier.login('70000000', 'contraseña');
    await tester.pump();
    expect(repo.requests, hasLength(3));
    expect(await storage.getCachedMe(), isNull);
    repo.respond('Cuenta nueva', id: 'cuenta-2');
    await login;
    retry.complete(MeProfile.fromJson(_profile('Tardío')));
    await tester.pump();
    expect((auth() as AuthAuthenticated).name, 'Cuenta nueva');
    expect(Session.userId, 'cuenta-2');
    expect(await storage.getToken(), 'token-2');
    expect(jsonDecode((await storage.getCachedMe())!), _profile('Cuenta nueva', id: 'cuenta-2'));
  });

  test('Guardar o borrar el token elimina el perfil anterior', () async {
    FlutterSecureStorage.setMockInitialValues({
      AppConstants.keyJwtToken: 'token-1',
      AppConstants.keyCachedMe: cachedProfile(),
    });
    final storage = SecureStorageService(const FlutterSecureStorage());
    await storage.saveToken('token-2');
    expect(await storage.getCachedMe(), isNull);
    await storage.saveCachedMe('token-1', cachedProfile());
    expect(await storage.getCachedMe(), isNull);
    await storage.saveCachedMe('token-2', cachedProfile());
    expect(await storage.getCachedMe(), isNotNull);
    await storage.deleteToken();
    expect(await storage.getToken(), isNull);
    expect(await storage.getCachedMe(), isNull);
  });

  for (final damaged in ['{', '{}']) {
    testWidgets('Descarta el perfil dañado ($damaged)', (tester) async {
      open(cached: damaged);
      await tester.pump();
      repo.offline();
      await tester.pump();
      expect(auth(), isA<AuthError>());
      expect(await storage.getCachedMe(), isNull);
      await tester.pump(const Duration(seconds: 3));
      repo.respond('Fresco');
      await tester.pump();
      expect((auth() as AuthAuthenticated).name, 'Fresco');
    });
  }

  testWidgets('Volver a primer plano adelanta el reintento sin duplicarlo', (tester) async {
    final notifier = open();
    await tester.pump();
    notifier.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(repo.requests, hasLength(1));
    repo.offline();
    await tester.pump();
    notifier.didChangeAppLifecycleState(AppLifecycleState.resumed);
    notifier.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(repo.requests, hasLength(2));
    await tester.pump(const Duration(seconds: 31));
    expect(repo.requests, hasLength(2));
    repo.respond('Fresco');
    await tester.pump();
    notifier.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(repo.requests, hasLength(2));
  });
}
