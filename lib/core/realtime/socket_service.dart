import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../config/app_features.dart';
import '../constants/app_enums.dart';
import '../constants/enum_codec.dart';
import '../network/api/rider_runs_api.dart';
import '../network/dto/dto.dart';
import '../network/json_utils.dart';
import '../providers/chat_provider.dart';
import '../providers/notifications_provider.dart';
import '../providers/orders_provider.dart';
import '../storage/storage_provider.dart';
import '../widgets/status_badge.dart' show BadgeType;
import '../v4/v4_providers.dart' show v4RefreshProvider;
import 'realtime_events.dart';

/// Estado de la conexión de Socket.IO (se ve en el menú ☰).
enum SocketStatus { off, connecting, connected, disconnected, error }

extension SocketStatusX on SocketStatus {
  String get label => switch (this) {
        SocketStatus.off => 'Sin sesión',
        SocketStatus.connecting => 'Conectando…',
        SocketStatus.connected => 'Chat${AppFeatures.paymentsEnabled ? ', pagos' : ''}'
            '${AppFeatures.deliveryAvailable ? ' y envíos' : ''} en vivo',
        SocketStatus.disconnected => 'Desconectado: se usa el respaldo por consulta',
        SocketStatus.error => 'No se pudo conectar: se usa el respaldo por consulta',
      };

  String get badge => switch (this) {
        SocketStatus.connected => 'En línea',
        SocketStatus.connecting => 'Conectando',
        SocketStatus.off => 'Apagado',
        _ => 'Sin conexión',
      };

  BadgeType get badgeType => switch (this) {
        SocketStatus.connected => BadgeType.success,
        SocketStatus.connecting => BadgeType.info,
        SocketStatus.off => BadgeType.neutral,
        _ => BadgeType.warning,
      };
}

/// Socket.IO del backend (04-tiempo-real.md), solo con la API y con sesión.
///
/// Se conecta con `auth: { token }` y traduce cada evento del servidor:
/// - `newMessage` / `inboxMessage` / `storeMessage` → mensajes y bandeja.
/// - `newChatSession` → recarga la bandeja de la tienda.
/// - `paymentConfirmed` / `newPaidOrder` → QR pagado y Mis ventas.
/// - `shipmentUpdated` → estado del envío y de sus órdenes.
/// - `error` → aviso en la conversación (o baneo por strikes).
/// Además publica cada evento en [RealtimeBus] para las pantallas que lo
/// escuchan. Si el socket se cae, el chat manda por REST y el pago sigue
/// con polling.
class SocketService extends Notifier<SocketStatus> {
  io.Socket? _socket;
  final Set<String> _joined = {};

  /// v4: envíos que la pantalla de seguimiento está mirando (se vuelven a
  /// pedir al reconectar).
  final Set<String> _tracked = {};

  /// v4: posiciones del repartidor sin enviar (socket caído): se mandan por
  /// `POST /delivery/location` al reconectar.
  final List<LocationPointDto> _pendingPoints = [];

  @override
  SocketStatus build() {
    ref.onDispose(_close);
    // Cambio de cuenta: nada de la sesión anterior (salas, envíos, puntos).
    _joined.clear();
    _tracked.clear();
    _pendingPoints.clear();
    if (AppEnv.useMock) return SocketStatus.off;
    final scope = ref.watch(sessionScopeProvider);
    if (scope == null) return SocketStatus.off;
    Future.microtask(_connect);
    return SocketStatus.connecting;
  }

  bool get isConnected => _socket?.connected ?? false;

  void _onCoinBalance(dynamic data) {
    final json = asJson(data);
    final balance = asInt(json['balance'], -1);
    if (balance < 0) return;
    _bus.emit(CoinBalanceEvent(
      balance: balance,
      paymentIntentId: asStringOrNull(json['paymentIntentId']),
      coins: json['coins'] == null ? null : asInt(json['coins']),
    ));
  }

  RealtimeBus get _bus => ref.read(realtimeBusProvider);

  void _set(SocketStatus status) {
    if (ref.mounted) state = status;
  }

  Future<void> _connect() async {
    final token = await ref.read(secureStorageServiceProvider).getToken();
    if (!ref.mounted) return;
    if (token == null) {
      _set(SocketStatus.off);
      return;
    }
    _close();
    final socket = io.io(
      AppEnv.apiUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          // Conexión nueva por sesión: sin esto socket_io_client reutiliza el
          // Manager de la URL y los mensajes salían con el usuario anterior
          // (la tienda escribía como la compradora que había cerrado sesión).
          .enableForceNew()
          .setExtraHeaders({'X-Tunnel-Skip-AntiPhishing-Page': 'true'})
          .disableAutoConnect()
          .enableReconnection()
          .build(),
    );
    _socket = socket;

    socket.onConnect((_) {
      _set(SocketStatus.connected);
      for (final id in _joined) {
        socket.emit('joinChat', {'chatSessionId': id});
      }
      _afterConnect();
    });
    socket.onDisconnect((reason) {
      _set(SocketStatus.disconnected);
      // Token inválido, cuenta no activa, baneo o encargado quitado: no se
      // reconecta; el perfil dice qué pasó (un 401 cierra la sesión).
      if (reason == 'io server disconnect') ref.read(authProvider.notifier).refreshMe();
    });
    socket.onConnectError((_) => _set(SocketStatus.error));

    socket.on('newMessage', (data) => _onMessage(data, joined: true));
    socket.on('inboxMessage', (data) => _onMessage(data, forStore: false));
    socket.on('storeMessage', (data) => _onMessage(data, forStore: true));
    socket.on('chatVideoFailed', _onChatVideoFailed);
    socket.on('newChatSession', _onNewSession);
    socket.on('paymentConfirmed', _onPaymentConfirmed);
    socket.on('newPaidOrder', _onNewPaidOrder);
    socket.on('shipmentUpdated', _onShipmentUpdated);
    socket.on('coins.credited', _onCoinBalance);
    socket.on('coins.updated', _onCoinBalance);
    socket.on('error', _onError);
    // v4: rastreo del repartidor.
    socket.on('trackingSnapshot', _onTrackingSnapshot);
    socket.on('riderLocationUpdated', _onRiderLocation);
    socket.on('deliveryProgress', _onDeliveryProgress);
    socket.on('riderNear', (data) => _onRiderNear(data, arrived: false));
    socket.on('riderArrived', (data) => _onRiderNear(data, arrived: true));

    socket.connect();
  }

  void _close() {
    final s = _socket;
    _socket = null;
    if (s == null) return;
    try {
      s.clearListeners();
      s.disconnect();
      s.dispose();
    } catch (_) {}
  }

  /// Unirse a una conversación para recibir sus `newMessage`.
  void joinChat(String chatSessionId) {
    _joined.add(chatSessionId);
    if (isConnected) _socket!.emit('joinChat', {'chatSessionId': chatSessionId});
  }

  /// `sendMessage { chatSessionId, content }`. false si no hay socket (el
  /// chat lo manda por REST).
  bool sendMessage(String chatSessionId, String content) {
    if (!isConnected) return false;
    joinChat(chatSessionId);
    _socket!.emit('sendMessage', {'chatSessionId': chatSessionId, 'content': content});
    return true;
  }

  // ── v4: rastreo ─────────────────────────────────────────────────────

  /// `trackShipment { shipmentId }`: el servidor responde con
  /// `trackingSnapshot` y luego manda `riderLocationUpdated`.
  void trackShipment(String shipmentId) {
    _tracked.add(shipmentId);
    if (isConnected) _socket!.emit('trackShipment', {'shipmentId': shipmentId});
  }

  void untrackShipment(String shipmentId) {
    _tracked.remove(shipmentId);
    if (isConnected) _socket!.emit('untrackShipment', {'shipmentId': shipmentId});
  }

  /// Repartidor con ruta activa: `riderLocation` cada 5–10 s. Sin socket se
  /// encola y se manda en lote al reconectar.
  void emitRiderLocation(LocationPointDto point) {
    if (isConnected) {
      _socket!.emit('riderLocation', point.toJson());
    } else {
      _pendingPoints.add(point);
      if (_pendingPoints.length > 500) _pendingPoints.removeAt(0);
    }
  }

  /// Al reconectar: vuelve a seguir los envíos y vacía la cola de posiciones.
  Future<void> _afterConnect() async {
    for (final id in _tracked) {
      _socket?.emit('trackShipment', {'shipmentId': id});
    }
    while (_pendingPoints.isNotEmpty && ref.mounted) {
      final batch = _pendingPoints.take(100).toList();
      _pendingPoints.removeRange(0, batch.length);
      try {
        await ref.read(riderRunsApiProvider).location(LocationBatchDto(points: batch));
      } catch (_) {
        break;
      }
    }
  }

  void _onTrackingSnapshot(dynamic data) {
    if (!ref.mounted) return;
    final j = asJson(data);
    _bus.emit(TrackingSnapshotEvent(shipmentId: asString(j['shipmentId']), json: j));
  }

  void _onRiderLocation(dynamic data) {
    if (!ref.mounted) return;
    final j = asJson(data);
    _bus.emit(RiderLocationUpdatedEvent(
      runId: asString(j['runId']),
      stopId: asStringOrNull(j['stopId']),
      lat: asDouble(j['lat']),
      lng: asDouble(j['lng']),
      heading: j['heading'] == null ? null : asDouble(j['heading']),
      speed: j['speed'] == null ? null : asDouble(j['speed']),
      ts: j['ts'] is num ? DateTime.fromMillisecondsSinceEpoch(asInt(j['ts'])) : (asDate(j['ts']) ?? DateTime.now()),
      distanceM: j['distanceM'] == null ? null : asDouble(j['distanceM']),
      etaSeconds: j['etaSeconds'] == null ? null : asInt(j['etaSeconds']),
      isPickup: j['type'] == 'PICKUP',
      shipmentId: asStringOrNull(j['shipmentId']),
    ));
  }

  void _onDeliveryProgress(dynamic data) {
    if (!ref.mounted) return;
    final j = asJson(data);
    _bus.emit(DeliveryProgressEvent(
      shipmentId: asString(j['shipmentId']),
      runId: asString(j['runId']),
      stopsAway: j['stopsAway'] == null ? null : asInt(j['stopsAway']),
      etaAt: asDate(j['etaAt']),
    ));
  }

  void _onRiderNear(dynamic data, {required bool arrived}) {
    if (!ref.mounted) return;
    final j = asJson(data);
    _bus.emit(RiderNearEvent(
      runId: asString(j['runId']),
      shipmentId: asStringOrNull(j['shipmentId']),
      stopId: asStringOrNull(j['stopId']),
      etaSeconds: j['etaSeconds'] == null ? null : asInt(j['etaSeconds']),
      arrived: arrived,
    ));
    ref.read(notificationsProvider.notifier).load();
  }

  // ── Eventos ─────────────────────────────────────────────────────────

  void _onMessage(dynamic data, {bool joined = false, bool forStore = false}) {
    if (!ref.mounted) return;
    final m = MessageEntity.fromJson(asJson(data));
    if (m.id.isEmpty) return;
    if (joined) {
      ref.read(chatMessagesProvider.notifier).appendRemote(m);
      final mine = m.senderId != null && m.senderId == Session.userId;
      if (mine && m.flaggedByFilter) {
        _bus.emit(ChatWarningEvent(message: kHiddenMessageWarning, chatSessionId: m.chatSessionId));
      }
    }
    ref.read(chatSessionsProvider.notifier).applyIncoming(m);
    if (!joined) {
      _bus.emit(ChatInboxEvent(chatSessionId: m.chatSessionId, content: m.content, kind: m.kind, forStore: forStore));
    }
  }

  void _onNewSession(dynamic data) {
    if (!ref.mounted) return;
    final id = asString(asJson(data)['id']);
    ref.read(chatSessionsProvider.notifier).load();
    _bus.emit(NewChatSessionEvent(chatSessionId: id));
  }

  void _onChatVideoFailed(dynamic data) {
    if (!ref.mounted) return;
    final json = asJson(data);
    final sessionId = asString(json['sessionId']);
    final videoId = asString(json['videoId']);
    if (sessionId.isEmpty || videoId.isEmpty) return;
    _bus.emit(ChatVideoFailedEvent(
      sessionId: sessionId,
      videoId: videoId,
      reason: asStringOrNull(json['reason']),
    ));
  }

  Future<void> _onPaymentConfirmed(dynamic data) async {
    if (!ref.mounted) return;
    final j = asJson(data);
    final intentId = asString(j['paymentIntentId']);
    // Primero el QR al día (PAID) para que la pantalla de pago avance.
    await ref.read(ordersProvider.notifier).loadIntent(intentId);
    if (!ref.mounted) return;
    _bus.emit(PaymentConfirmedEvent(
      paymentIntentId: intentId,
      purpose: enumFromApi(PaymentPurpose.values, j['purpose'], PaymentPurpose.checkout),
      status: enumFromApi(IntentStatus.values, j['status'], IntentStatus.paid),
      paidAt: asDate(j['paidAt']) ?? DateTime.now(),
      orderIds: asStringList(j['orderIds']),
    ));
    ref.read(notificationsProvider.notifier).load();
    ref.invalidate(lastExpiredProvider);
    // v4: el pago de un plan activa la suscripción.
    if (j['purpose'] == 'SUBSCRIPTION') {
      ref.read(v4RefreshProvider.notifier).state++;
      // El plan y la comisión vigentes salen de `/users/me`.
      await ref.read(authProvider.notifier).refreshMe();
    }
  }

  void _onNewPaidOrder(dynamic data) {
    if (!ref.mounted) return;
    final j = asJson(data);
    ref.read(ordersProvider.notifier).salesChanged();
    _bus.emit(NewPaidOrderEvent(
      paymentIntentId: asString(j['paymentIntentId']),
      // Llega a la sala de la tienda: es la tienda propia (o donde es encargado).
      sellerId: CatalogMockData.currentSellerId,
      paidAt: asDate(j['paidAt']) ?? DateTime.now(),
      orderIds: asStringList(j['orderIds']),
    ));
    ref.read(notificationsProvider.notifier).load();
  }

  void _onShipmentUpdated(dynamic data) {
    if (!ref.mounted) return;
    final j = asJson(data);
    final shipmentId = asString(j['shipmentId']);
    final status = enumFromApi(DeliveryStatus.values, j['status'], DeliveryStatus.awaitingStore);
    final orders = [
      for (final o in asJsonList(j['orders']))
        (id: asString(o['id']), deliveryStatus: enumFromApi(DeliveryStatus.values, o['deliveryStatus'], status)),
    ];
    ref.read(ordersProvider.notifier).applyShipmentUpdate(shipmentId, status, orders);
    // v4: recibido en depósito, cargado o despachado → seguimiento al día.
    ref.read(v4RefreshProvider.notifier).state++;
    _bus.emit(ShipmentUpdatedEvent(
      shipmentId: shipmentId,
      paymentIntentId: asString(j['paymentIntentId']),
      status: status,
      orders: orders,
      updatedAt: asDate(j['updatedAt']) ?? DateTime.now(),
    ));
  }

  void _onError(dynamic data) {
    if (!ref.mounted) return;
    final json = asJson(data);
    final text = asInt(json['statusCode']) == 403 && json['code'] != 'STORE_PAUSED'
        ? chatBlockedMessage
        : data is String ? data : asString(json['message'], data?.toString() ?? '');
    if (text.isEmpty) return;
    if (text.contains('suspendida por infracciones')) {
      _close();
      ref.read(authProvider.notifier).bannedByStrikes();
      return;
    }
    _bus.emit(ChatWarningEvent(message: text));
  }
}

final socketServiceProvider = NotifierProvider<SocketService, SocketStatus>(SocketService.new);

/// Estado del socket para la UI.
final socketStatusProvider = Provider<SocketStatus>((ref) => ref.watch(socketServiceProvider));
