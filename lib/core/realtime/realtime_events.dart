import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_enums.dart';

// Eventos en tiempo real del backend v3 (Socket.IO, ver 04-tiempo-real.md).
// En demo los emiten los providers en el mismo momento en que el backend los
// mandaría; con la API los publica `SocketService` (socket_service.dart) al
// recibirlos de Socket.IO, así las pantallas no cambian.
// Son best-effort: sin socket se sigue con polling.

sealed class RealtimeEvent {
  const RealtimeEvent();
}

/// `paymentConfirmed`: al dueño del QR (comprador; en destacados, la tienda),
/// también cuando se recupera un pago tardío.
class PaymentConfirmedEvent extends RealtimeEvent {
  const PaymentConfirmedEvent({
    required this.paymentIntentId,
    required this.purpose,
    required this.status,
    required this.paidAt,
    this.orderIds = const [],
  });
  final String paymentIntentId;
  final PaymentPurpose purpose;
  final IntentStatus status;
  final DateTime paidAt;
  final List<String> orderIds;
}

/// `newPaidOrder`: a la sala de cada tienda con órdenes en ese pago (mismo
/// payload que `paymentConfirmed`).
class NewPaidOrderEvent extends RealtimeEvent {
  const NewPaidOrderEvent({required this.paymentIntentId, required this.sellerId, required this.paidAt, this.orderIds = const []});
  final String paymentIntentId;
  final String sellerId;
  final DateTime paidAt;
  final List<String> orderIds;
}

/// `shipmentUpdated`: comprador y tiendas del envío en cada cambio de estado.
class ShipmentUpdatedEvent extends RealtimeEvent {
  const ShipmentUpdatedEvent({
    required this.shipmentId,
    required this.paymentIntentId,
    required this.status,
    required this.orders,
    required this.updatedAt,
  });
  final String shipmentId;
  final String paymentIntentId;
  final DeliveryStatus status;
  final List<({String id, DeliveryStatus deliveryStatus})> orders;
  final DateTime updatedAt;

  List<String> get orderIds => [for (final o in orders) o.id];
}

/// Mensaje de chat. `inboxMessage` (comprador, por cada mensaje de la tienda
/// aunque no esté en la conversación) o `storeMessage` (tienda, por cada
/// mensaje de un comprador).
class ChatInboxEvent extends RealtimeEvent {
  const ChatInboxEvent({required this.chatSessionId, required this.content, required this.kind, this.forStore = false});
  final String chatSessionId;
  final String content;
  final MessageKind kind;

  /// true = `storeMessage`; false = `inboxMessage`.
  final bool forStore;
}

/// `newChatSession`: un comprador abrió una conversación con la tienda.
class NewChatSessionEvent extends RealtimeEvent {
  const NewChatSessionEvent({required this.chatSessionId});
  final String chatSessionId;
}

/// Aviso del chat para mostrar en la conversación: el filtro ocultó un
/// mensaje propio o el socket respondió `error` («Estás enviando mensajes
/// demasiado rápido…»). [chatSessionId] null = cualquier conversación.
class ChatWarningEvent extends RealtimeEvent {
  const ChatWarningEvent({required this.message, this.chatSessionId});
  final String message;
  final String? chatSessionId;
}

class ChatVideoFailedEvent extends RealtimeEvent {
  const ChatVideoFailedEvent({
    required this.sessionId,
    required this.videoId,
    this.reason,
  });

  final String sessionId;
  final String videoId;
  final String? reason;
}

// ── v4 (2026-10-14): rastreo del repartidor ───────────────────────────

/// `riderLocationUpdated`: posición del repartidor cuando la parada de la
/// tienda (`type: PICKUP`) o la entrega del comprador (`type: DROPOFF`) es
/// la siguiente. Máximo 1 cada 5 s.
class RiderLocationUpdatedEvent extends RealtimeEvent {
  const RiderLocationUpdatedEvent({
    required this.runId,
    required this.lat,
    required this.lng,
    required this.ts,
    this.stopId,
    this.heading,
    this.speed,
    this.distanceM,
    this.etaSeconds,
    this.isPickup = false,
    this.shipmentId,
  });
  final String runId;
  final String? stopId;
  final double lat;
  final double lng;
  final double? heading;
  final double? speed;
  final DateTime ts;
  final double? distanceM;
  final int? etaSeconds;

  /// `type: 'PICKUP'` (tienda) o `'DROPOFF'` (comprador).
  final bool isPickup;
  final String? shipmentId;
}

/// `deliveryProgress`: al avanzar la ruta («faltan N paradas»).
class DeliveryProgressEvent extends RealtimeEvent {
  const DeliveryProgressEvent({required this.shipmentId, required this.runId, this.stopsAway, this.etaAt});
  final String shipmentId;
  final String runId;
  final int? stopsAway;
  final DateTime? etaAt;
}

/// `riderNear` (≤ 500 m o ETA ≤ 5 min) y `riderArrived` (≤ 100 m), una sola
/// vez por parada. Comprador: [shipmentId]; tienda: [stopId].
class RiderNearEvent extends RealtimeEvent {
  const RiderNearEvent({required this.runId, this.shipmentId, this.stopId, this.etaSeconds, this.arrived = false});
  final String runId;
  final String? shipmentId;
  final String? stopId;
  final int? etaSeconds;

  /// true = `riderArrived`.
  final bool arrived;
}

/// `trackingSnapshot`: estado inicial al llamar `trackShipment` (misma forma
/// que `GET /shipments/:id/tracking`).
class TrackingSnapshotEvent extends RealtimeEvent {
  const TrackingSnapshotEvent({required this.shipmentId, required this.json});
  final String shipmentId;
  final Map<String, dynamic> json;
}

/// Saldo absoluto enviado a la cuenta por `coins.credited` o `coins.updated`.
class CoinBalanceEvent extends RealtimeEvent {
  const CoinBalanceEvent({required this.balance, this.paymentIntentId, this.coins});
  final int balance;
  final String? paymentIntentId;
  final int? coins;
}

class RealtimeBus {
  final _controller = StreamController<RealtimeEvent>.broadcast();

  Stream<RealtimeEvent> get stream => _controller.stream;

  void emit(RealtimeEvent event) {
    if (!_controller.isClosed) _controller.add(event);
  }

  void dispose() => _controller.close();
}

final realtimeBusProvider = Provider<RealtimeBus>((ref) {
  final bus = RealtimeBus();
  ref.onDispose(bus.dispose);
  return bus;
});

/// Último evento recibido (para `ref.listen` en las pantallas).
final realtimeEventsProvider = StreamProvider<RealtimeEvent>((ref) => ref.watch(realtimeBusProvider).stream);
