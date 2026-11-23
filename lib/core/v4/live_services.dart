import '../config/app_features.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../location/location_service.dart';
import '../network/dto/dto.dart';
import '../../features/notifications/presentation/screens/notification_history_screen.dart' show appRouteForLink;
import '../providers/devices_provider.dart';
import '../providers/logistics_provider.dart';
import '../providers/notifications_provider.dart';
import '../push/push_service.dart';
import '../providers/orders_provider.dart';
import '../realtime/realtime_events.dart';
import '../realtime/socket_service.dart';
import '../router/app_router.dart';
import 'v4_providers.dart';

/// Avisos de la app fuera de cualquier pantalla (SnackBar global).
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Servicios en vivo de v4 que corren mientras la app está abierta:
/// - **Avisos** `riderNear` / `riderArrived` para el comprador (su entrega)
///   y la tienda (su recojo), con un atajo al seguimiento.
/// - **GPS del repartidor** (solo con el servidor): mientras tenga una ruta
///   en curso o un envío prioritario activo, manda `riderLocation` cada 5 s
///   (o lo encola y lo manda en lote al reconectar). 05-11-2026: mientras
///   está **en turno** sin trabajo (motos en espera) manda
///   `POST /delivery/location` cada 20 s: el back la usa para elegir la moto
///   más cercana. En demo el mock mueve al repartidor solo, así que no se
///   usa el GPS.
class LiveServices extends ConsumerStatefulWidget {
  const LiveServices({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<LiveServices> createState() => _LiveServicesState();
}

class _LiveServicesState extends ConsumerState<LiveServices> {
  StreamSubscription<LocationFix>? _gps;
  DateTime _lastSent = DateTime(2000);

  /// Vuelve a pedir `GET /delivery/me/shifts` cada 60 s (el turno empieza o
  /// termina con la app abierta).
  Timer? _shiftPoll;

  // ── Push (Firebase) ── solo si hay configuración de Firebase y servidor.
  final List<StreamSubscription<dynamic>> _push = [];
  String? _pushUser;

  @override
  void initState() {
    super.initState();
    if (!PushService.available || !AppEnv.useApi) return;
    _push
      ..add(PushService.onTokenRefresh.listen((t) => ref.read(devicesProvider.notifier).setPushToken(t)))
      ..add(PushService.onMessage.listen((m) {
        if (_ignoreDeliveryPush(PushService.linkOf(m), m.data['type'])) return;
        // Con la app abierta: aviso arriba y la bandeja al día.
        ref.read(notificationsProvider.notifier).load();
        final title = m.notification?.title ?? m.data['title'] as String?;
        final body = m.notification?.body ?? m.data['body'] as String?;
        if (title == null && body == null) return;
        final link = PushService.linkOf(m);
        rootMessengerKey.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text([if (title != null) title, if (body != null) body].join('\n')),
            duration: const Duration(seconds: 6),
            action: link == null ? null : SnackBarAction(label: 'Ver', onPressed: () => _openLink(link)),
          ));
      }))
      ..add(PushService.onMessageOpenedApp.listen((m) {
        final link = PushService.linkOf(m);
        if (link != null && !_ignoreDeliveryPush(link, m.data['type'])) _openLink(link);
      }));
    PushService.initialMessage().then((m) {
      final link = m == null ? null : PushService.linkOf(m);
      if (link != null && mounted && !_ignoreDeliveryPush(link, m?.data['type'])) Future<void>.delayed(const Duration(seconds: 2), () => _openLink(link));
    });
  }

  bool _ignoreDeliveryPush(String? link, Object? type) =>
      !ref.read(AppFeatures.deliveryEnabled) &&
      ((link != null && isDeliveryRoute(Uri.tryParse(appRouteForLink(link))?.path ?? '')) ||
          RegExp('rider|shipment|delivery|warehouse', caseSensitive: false)
              .hasMatch(type?.toString() ?? ''));

  void _openLink(String link) {
    if (!mounted || _ignoreDeliveryPush(link, null)) return;
    ref.read(routerProvider).push(appRouteForLink(link));
  }

  /// Con sesión: pide permiso, obtiene el token FCM y lo registra
  /// (`POST /users/me/devices`). Una vez por cuenta.
  void _syncPush(AuthState auth) {
    if (!PushService.available || !AppEnv.useApi) return;
    final user = auth is AuthAuthenticated ? Session.userId : null;
    if (user == null) {
      _pushUser = null;
      return;
    }
    if (_pushUser == user) return;
    _pushUser = user;
    PushService.requestToken().then((token) {
      if (token != null && mounted) ref.read(devicesProvider.notifier).setPushToken(token);
    });
  }

  @override
  void dispose() {
    _gps?.cancel();
    _shiftPoll?.cancel();
    for (final s in _push) {
      s.cancel();
    }
    super.dispose();
  }

  void _onEvent(RealtimeEvent e) {
    if (e is! RiderNearEvent || !ref.read(AppFeatures.deliveryEnabled)) return;
    final auth = ref.read(authProvider);
    if (auth is! AuthAuthenticated) return;
    final forStore = e.shipmentId == null && e.stopId != null;
    final minutes = e.etaSeconds == null ? null : (e.etaSeconds! / 60).ceil();
    final text = forStore
        ? (e.arrived
            ? 'El repartidor llegó a tu tienda: entrégale los paquetes con su etiqueta.'
            : 'El repartidor va a tu tienda${minutes == null ? '' : ' (≈ $minutes min)'}. Ten los paquetes listos.')
        : (e.arrived
            ? 'El repartidor llegó con tu pedido. Ten a mano tu PIN o tu QR de entrega.'
            : 'Tu pedido está cerca${minutes == null ? '' : ' (≈ $minutes min)'}.');
    HapticFeedback.mediumImpact();
    final shipmentId = e.shipmentId;
    rootMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 6),
        action: shipmentId == null
            ? null
            : SnackBarAction(label: 'Ver', onPressed: () => ref.read(routerProvider).push('/tracking/$shipmentId')),
      ));
  }

  /// ¿El repartidor tiene trabajo en curso (ruta iniciada o envío tomado)?
  bool _hasActiveWork(AuthState auth) {
    if (!ref.read(AppFeatures.deliveryEnabled) || !AppEnv.useApi || auth is! AuthAuthenticated || auth.activeRole != AppRole.delivery) return false;
    final rider = ref.read(currentRiderProvider);
    if (rider == null) return false;
    final runs = ref.read(myRunsProvider(false)).value ?? const <DeliveryRunDto>[];
    if (runs.any((r) => r.status == RunStatus.inProgress)) return true;
    return ref.read(riderShipmentsProvider).any(
          (s) => s.currentRiderId == rider.id && (s.status == DeliveryStatus.assigned || s.status == DeliveryStatus.pickedUp || s.status == DeliveryStatus.inTransit),
        );
  }

  /// 05-11-2026: el repartidor está en un turno ahora (`GET /delivery/me/shifts`).
  bool _onDuty(AuthState auth) {
    if (!ref.read(AppFeatures.deliveryEnabled) || !AppEnv.useApi || auth is! AuthAuthenticated || auth.activeRole != AppRole.delivery) return false;
    return ref.read(myShiftsProvider).value?.onDuty ?? false;
  }

  /// Repartidor con el servidor: refresca sus turnos cada 60 s.
  void _syncShiftPoll(AuthState auth) {
    final rider = ref.read(AppFeatures.deliveryEnabled) && AppEnv.useApi && auth is AuthAuthenticated && auth.activeRole == AppRole.delivery;
    if (rider && _shiftPoll == null) {
      _shiftPoll = Timer.periodic(const Duration(seconds: 60), (_) {
        if (mounted) ref.invalidate(myShiftsProvider);
      });
    } else if (!rider && _shiftPoll != null) {
      _shiftPoll?.cancel();
      _shiftPoll = null;
    }
  }

  void _syncGps() {
    final auth = ref.read(authProvider);
    final share = _hasActiveWork(auth) || _onDuty(auth);
    if (share && _gps == null) {
      final socket = ref.read(socketServiceProvider.notifier);
      // `background`: sigue con la pantalla apagada o la app en segundo
      // plano (notificación fija en Android) hasta que termine el trabajo
      // o el turno.
      _gps = LocationService.watch(background: true).listen((fix) {
        final point = LocationPointDto(
          lat: fix.point.lat,
          lng: fix.point.lng,
          accuracy: fix.accuracy?.round(),
          heading: fix.heading?.round(),
          speed: fix.speed,
          ts: fix.at.millisecondsSinceEpoch,
        );
        final working = _hasActiveWork(ref.read(authProvider));
        // Con trabajo: socket cada 5 s. En turno esperando: HTTP cada 20 s.
        final every = working ? const Duration(seconds: 5) : const Duration(seconds: 20);
        if (DateTime.now().difference(_lastSent) < every) return;
        _lastSent = DateTime.now();
        if (working) {
          socket.emitRiderLocation(point);
        } else {
          ref.read(v4RepositoryProvider).sendLocationBatch([point]).ignore();
        }
      });
    } else if (!share && _gps != null) {
      _gps?.cancel();
      _gps = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      final e = next.value;
      if (e != null) _onEvent(e);
    });
    final auth = ref.watch(authProvider);
    if (ref.watch(AppFeatures.deliveryEnabled) &&
        AppEnv.useApi && auth is AuthAuthenticated && auth.activeRole == AppRole.delivery) {
      // Se vuelve a evaluar cuando cambian las rutas o los envíos del repartidor.
      ref.listen(myRunsProvider(false), (_, __) => _syncGps());
      ref.listen(riderShipmentsProvider, (_, __) => _syncGps());
      // 05-11-2026: en turno también se comparte la ubicación.
      ref.listen(myShiftsProvider, (_, __) => _syncGps());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncShiftPoll(ref.read(authProvider));
      _syncGps();
      _syncPush(ref.read(authProvider));
    });
    // Se ve siempre en qué modo está la app: demo (datos de ejemplo) o
    // servidor (backend real). Se cambia en el menú ☰ → «Modo demo».
    if (!AppEnv.isDemo) return widget.child;
    return Banner(
      message: 'DEMO',
      location: BannerLocation.bottomEnd,
      color: const Color(0xCCE65100),
      child: widget.child,
    );
  }
}
