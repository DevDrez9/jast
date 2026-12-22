/// Modo activo de la app. Un usuario puede tener varios roles
/// (`BUYER`, `SELLER`, `STORE_MANAGER`, `DELIVERY`, `ADMIN`,
/// `WAREHOUSE_OPERATOR`) y elige con cuál navegar.
enum AppRole { buyer, seller, storeManager, delivery, admin, warehouseOperator }

enum BolivianDepartment {
  laPaz,
  cochabamba,
  santaCruz,
  oruro,
  potosi,
  tarija,
  chuquisaca,
  beni,
  pando,
}

enum AccountStatus {
  pendingVerification,
  active,
  suspended,
  banned,
}

enum KycStatus {
  unverified,
  pending,
  approved,
  rejected,
  manualReview,
}

enum ProductStatus {
  active,
  paused,
  banned,
}

/// Estado del envío (`Shipment.status`); cada orden lo copia en
/// `deliveryStatus`. Lo mueven el repartidor y el admin; la tienda solo
/// marca su parte como lista (`PATCH /orders/:id/ready`).
enum DeliveryStatus {
  awaitingStore,
  awaitingHandoff,
  readyForPickup,
  assigned,
  pickedUp,

  /// v4 (estándar): el paquete está en el depósito.
  atWarehouse,
  withCarrier,
  atDestCity,
  inTransit,
  delivered,
  failedDelivery,
  returnedToStore,
}

enum PaymentStatus {
  awaitingQr,
  heldInEscrow,
  processingPayout,
  releasedToSeller,
  refunded,
  disputed,
}

/// Estado del QR (`PaymentIntent.status`). Un QR cubre un checkout entero
/// (productos + envío) o una compra de destacado.
enum IntentStatus {
  awaitingPayment,
  paid,
  expired,
  cancelled,
  partiallyRefunded,
  refunded,
}

/// Para qué es el QR.
enum PaymentPurpose { checkout, featured, subscription }

/// Autor de un mensaje del chat.
enum MessageKind { buyer, seller, staff, autoReply, system, location, saleOffer, paymentQr, paymentProof }

/// Destacados pagados.
enum FeaturedTarget { product, store }

enum PlacementStatus { awaitingPayment, scheduled, active, expired, cancelled }

/// `POST /analytics/views { type }`.
enum ViewTarget { product, store }

/// Tipo de ticket de soporte que se puede crear.
enum SupportEntityType { order, review, payment, general, user, product, live, video }

/// Por qué falló el pago a la tienda (`payoutFailureCode`).
enum PayoutFailureCode { noBankAccount, rejected, gatewayError }

/// Tema de una consulta GENERAL («Otro problema» en Ayuda y reclamos).
enum SupportTopic {
  account,
  payout,
  rider,
  other;

  String get label => switch (this) {
        SupportTopic.account => 'Mi cuenta',
        SupportTopic.payout => 'Cobros de mi tienda / un pago que no aparece',
        SupportTopic.rider => 'Solicitud de repartidor',
        SupportTopic.other => 'Otro',
      };
}

/// Tramo de un envío interciudad que el admin asigna (`leg`).
enum ShipmentLeg { pickup, dropoff }

enum ChatStage {
  consultaNueva,
  porConcretar,
  ventaConcluida,
  cerradoDisputa;

  static ChatStage fromApi(String value) {
    switch (value) {
      case 'CONSULTA_NUEVA':
        return ChatStage.consultaNueva;
      case 'POR_CONCRETAR':
        return ChatStage.porConcretar;
      case 'VENTA_CONCLUIDA':
        return ChatStage.ventaConcluida;
      case 'CERRADO_DISPUTA':
        return ChatStage.cerradoDisputa;
      default:
        return ChatStage.consultaNueva;
    }
  }

  String toApi() {
    switch (this) {
      case ChatStage.consultaNueva:
        return 'CONSULTA_NUEVA';
      case ChatStage.porConcretar:
        return 'POR_CONCRETAR';
      case ChatStage.ventaConcluida:
        return 'VENTA_CONCLUIDA';
      case ChatStage.cerradoDisputa:
        return 'CERRADO_DISPUTA';
    }
  }
}

enum SellerChatTab {
  nuevos,
  negociacion,
  concretadas;

  String get label {
    switch (this) {
      case SellerChatTab.nuevos:
        return 'Nuevos';
      case SellerChatTab.negociacion:
        return 'En negociación';
      case SellerChatTab.concretadas:
        return 'Concretadas';
    }
  }

  String get emptyText {
    switch (this) {
      case SellerChatTab.nuevos:
        return 'No tienes chats nuevos.';
      case SellerChatTab.negociacion:
        return 'No tienes chats en negociación.';
      case SellerChatTab.concretadas:
        return 'No tienes ventas concretadas.';
    }
  }

  bool matches(ChatStage stage) {
    switch (this) {
      case SellerChatTab.nuevos:
        return stage == ChatStage.consultaNueva;
      case SellerChatTab.negociacion:
        return stage == ChatStage.porConcretar || stage == ChatStage.cerradoDisputa;
      case SellerChatTab.concretadas:
        return stage == ChatStage.ventaConcluida;
    }
  }
}

enum SupportTicketStatus {
  open,
  inProgress,
  resolved,
  closed,
}

enum OfferDiscountType {
  percentage,
  fixedAmount,
}

enum OfferStatus {
  active,
  expired,
  soldOut,
  cancelled,
}

enum SubscriptionTier {
  particular,
  segundaMano,
  oficial,
}

enum BuyerTier {
  frecuente,
  activo,
  destacado,
  premium,
}

/// Plataforma del dispositivo para push (`RegisterDeviceDto.platform`).
enum DevicePlatform { android, ios, web }

/// Tipo de delivery de un checkout (`DeliveryType`). PRIORITY solo aplica a
/// envíos dentro de la misma zona de reparto y tiene tarifa propia.
enum DeliveryType {
  standard,
  priority;

  bool get isPriority => this == DeliveryType.priority;

  String get label => isPriority ? 'Prioritario' : 'Estándar';
}

// ── v4 (2026-10-14) ───────────────────────────────────────────────────

/// `deliveryProfile.riderType`: el prioritario (moto) recibe envíos
/// prioritarios asignados; el estándar trabaja por rutas desde el depósito.
enum RiderType { priority, standard }

/// `deliveryProfile.employmentType` (05-11-2026): personal propio o asociado.
enum EmploymentType { staff, associate }

/// Turno de reparto (05-11-2026): recojo (tiendas → depósito), entrega
/// (depósito → compradores) o motos prioritarias en espera.
enum ShiftType { pickup, delivery, priority }

/// Rutas de hoy de un turno PICKUP/DELIVERY (`generationToday`, back 05-11
/// noche): ya generadas, todavía no o el turno terminó sin generarse.
enum ShiftGeneration { done, pending, missed }

/// Opción de un plan: solo comisión, mensual o anual.
enum BillingPeriod { none, monthly, annual }

enum SellerSubscriptionStatus { pendingPayment, active, grace, expired, cancelled }

/// Premio «1 destacado gratis cada N ventas».
enum FeaturedCreditStatus { available, used, revoked }

/// `benefits[].code` de un plan.
enum PlanBenefitCode { earningsReport, featuredEverySales, livesWithoutVerification }

/// Verificación de identidad (rostro + carnet).
enum IdentityPurpose { seller, rider }

enum IdentityStatus { pending, processing, manualReview, approved, rejected }

/// Solicitud para ser repartidor.
enum RiderApplicationStatus { draft, submitted, needsChanges, approved, rejected }

/// Ruta de reparto: recojo (mañana), entrega (tarde) o prioritaria.
enum RunType { pickup, delivery, priority }

enum RunStatus { planned, assigned, inProgress, completed, cancelled }

/// Fase de una ruta PRIORITY en curso (back 05-11 noche): yendo a la tienda
/// o en camino al comprador. null en las demás rutas.
enum RunPhase { toStore, toBuyer }

enum StopType { storePickup, warehouse, buyerDropoff }

enum StopStatus { pending, arrived, done, failed, skipped }

/// Cómo se confirmó un traspaso del paquete.
enum HandoffMethod { qr, pin, manual }

/// Qué pasó al escanear (`POST /handoffs/scan` → `action`).
enum HandoffAction { storePickup, warehouseReceived, loadedForDelivery, delivered }

/// Línea de tiempo de custodia de un paquete.
enum CustodyEventType {
  storePickup,
  warehouseReceived,
  loadedForDelivery,
  dispatchedToCarrier,
  destWarehouseReceived,
  delivered,
  deliveryFailed,
  returnedToWarehouse,
}

/// Próximo paso de un envío en el inventario del depósito.
enum InventoryNextStep { dispatchToCarrier, deliveryRun, waitingPackages }

/// Proveedor de mapas y rutas del backend.
enum MapsProvider { mapbox, local }

/// Foto de la verificación de identidad.
enum IdentityDocumentKind { ciFront, ciBack, selfie }
