import 'core/auth/account_restriction_provider.dart';
import 'features/account/account_restriction_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app/app_restart.dart';
import 'core/auth/auth_provider.dart';
import 'core/config/app_env.dart';
import 'core/config/app_features.dart';
import 'core/platform/ime_reset.dart';
import 'core/providers/devices_provider.dart';
import 'core/providers/favorites_provider.dart';
import 'core/providers/share_provider.dart';
import 'core/push/push_service.dart';
import 'core/realtime/socket_service.dart';
import 'core/theme/app_theme.dart';
import 'core/v4/live_services.dart';
import 'core/router/app_router.dart';
import 'core/storage/storage_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    // WebRTC fija los atributos de audio solo en la primera inicialización.
    try {
      await rtc.WebRTC.initialize(options: {
        'androidAudioConfiguration': rtc.AndroidAudioConfiguration.media.toMap(),
      });
    } catch (error) {
      debugPrint('No se pudo inicializar el audio multimedia de WebRTC: $error');
    }
  }
  ImeReset.install();

  final sharedPreferences = await SharedPreferences.getInstance();
  // Push (Firebase): se apaga solo si falta google-services.json.
  await PushService.init();
  // Modo demo / servidor elegido en el menú ☰ (se guarda en el teléfono).
  AppEnv.load(sharedPreferences);

  runApp(
    // Al cambiar el modo demo se crea un ProviderScope nuevo (AppRestart).
    ValueListenableBuilder<int>(
      valueListenable: AppRestart.generation,
      builder: (context, generation, _) => ProviderScope(
        key: ValueKey(generation),
        // Un solo reintento automático (Riverpod 3 reintenta hasta 10 veces):
        // si el back no responde, la pantalla muestra el error y «Reintentar».
        retry: (retryCount, error) => retryCount >= 1 ? null : const Duration(seconds: 2),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        ],
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Socket.IO: solo con la API y con sesión (chat, pagos y envíos en vivo).
    // (`listen` lo mantiene vivo sin redibujar la app en cada cambio).
    ref.listen(socketServiceProvider, (_, __) {});
    // GET /config/share al iniciar (se guarda): decide si se ve «Compartir».
    ref.listen(appConfigProvider, (_, _) {});
    ref.listen(shareConfigProvider, (_, __) {});
    // Al iniciar sesión (API): sube los favoritos guardados sin sesión y
    // registra el teléfono para push. Va aquí y no en AuthNotifier porque
    // esos providers dependen de la sesión (sería una dependencia circular).
    ref.listen<String?>(sessionScopeProvider, (prev, next) {
      if (!AppEnv.useApi || next == null || prev == next) return;
      ref.read(favoritesProvider.notifier).syncFromDevice();
      ref.read(devicesProvider.notifier).registerThisDevice();
    });
    final restriction = ref.watch(accountRestrictionProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Jast',
      theme: AppTheme.lightTheme,
      routerDelegate: router.routerDelegate,
      routeInformationParser: router.routeInformationParser,
      routeInformationProvider: router.routeInformationProvider,
      backButtonDispatcher: ref.watch(appBackButtonDispatcherProvider),
      debugShowCheckedModeBanner: false,
      // Sin esto los tooltips y diálogos del sistema salían en inglés
      // («Back», «Open navigation menu»).
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // v4: avisos «el repartidor está cerca» y GPS del repartidor (servidor).
      scaffoldMessengerKey: rootMessengerKey,
      // El tamaño de letra del teléfono se respeta hasta 1,15×: más grande
      // desbordaba tarjetas y filas en pantallas de 360 dp.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: media.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.15)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                excluding: restriction != null,
                child: LiveServices(child: child ?? const SizedBox.shrink()),
              ),
              if (restriction != null) AccountRestrictionView(restriction: restriction),
            ],
          ),
        );
      },
    );
  }
}
