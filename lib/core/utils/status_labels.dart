import '../constants/app_enums.dart';
import '../models/commerce_models.dart';
import '../widgets/status_badge.dart';

/// Etiquetas en español y tipo de badge para cada enum del backend.
/// Una sola fuente: nunca mostrar `status.name` al usuario.

extension PaymentStatusX on PaymentStatus {
  /// Texto para el comprador (05-estados-y-reglas).
  String get label => switch (this) {
        PaymentStatus.awaitingQr => 'Pendiente de pago',
        PaymentStatus.heldInEscrow => 'Pagado (protegido)',
        PaymentStatus.processingPayout => 'Completado',
        PaymentStatus.releasedToSeller => 'Completado',
        PaymentStatus.refunded => 'Cancelado / reembolsado',
        PaymentStatus.disputed => 'En disputa',
      };

  /// Texto para la tienda.
  String get storeLabel => switch (this) {
        PaymentStatus.awaitingQr => 'Esperando pago',
        PaymentStatus.heldInEscrow => 'Pagado: prepara el pedido',
        PaymentStatus.processingPayout => 'Transfiriendo a tu cuenta',
        PaymentStatus.releasedToSeller => 'Cobrado',
        PaymentStatus.refunded => 'Cancelado',
        PaymentStatus.disputed => 'En disputa (fondos congelados)',
      };

  BadgeType get badge => switch (this) {
        PaymentStatus.awaitingQr => BadgeType.warning,
        PaymentStatus.heldInEscrow => BadgeType.info,
        PaymentStatus.processingPayout => BadgeType.success,
        PaymentStatus.releasedToSeller => BadgeType.success,
        PaymentStatus.refunded => BadgeType.neutral,
        PaymentStatus.disputed => BadgeType.error,
      };
}

extension StoreOrderStatusX on Order {
  String? get coordinatedHandoffPendingLabel {
    if (!isCoordinated) return null;
    if (sellerDeliveredAt != null && buyerConfirmedAt == null) {
      return 'Entregado: espera confirmación';
    }
    if (buyerConfirmedAt != null && sellerDeliveredAt == null) {
      return 'Recibido: espera a la tienda';
    }
    return null;
  }

  String storeStatusLabel({required bool showDelivery}) {
    if (paymentStatus == PaymentStatus.heldInEscrow) {
      final handoffLabel = coordinatedHandoffPendingLabel;
      if (handoffLabel != null) return handoffLabel;
      if (showDelivery && readyAt != null) return 'Listo: espera al repartidor';
    }
    return paymentStatus.storeLabel;
  }
}

extension DeliveryStatusX on DeliveryStatus {
  String get label => switch (this) {
        DeliveryStatus.awaitingHandoff => 'Entrega por coordinar',
        DeliveryStatus.awaitingStore => 'Preparando en tienda',
        DeliveryStatus.readyForPickup => 'Listo para recoger',
        DeliveryStatus.assigned => 'Repartidor asignado',
        DeliveryStatus.pickedUp => 'Recogido',
        DeliveryStatus.atWarehouse => 'En el depósito',
        DeliveryStatus.withCarrier => 'En encomienda',
        DeliveryStatus.atDestCity => 'En tu ciudad',
        DeliveryStatus.inTransit => 'En camino',
        DeliveryStatus.delivered => 'Entregado',
        DeliveryStatus.failedDelivery => 'Entrega fallida',
        DeliveryStatus.returnedToStore => 'Devuelto a la tienda',
      };

  BadgeType get badge => switch (this) {
        DeliveryStatus.awaitingHandoff => BadgeType.warning,
        DeliveryStatus.awaitingStore => BadgeType.warning,
        DeliveryStatus.readyForPickup => BadgeType.info,
        DeliveryStatus.assigned => BadgeType.info,
        DeliveryStatus.pickedUp => BadgeType.info,
        DeliveryStatus.atWarehouse => BadgeType.info,
        DeliveryStatus.withCarrier => BadgeType.info,
        DeliveryStatus.atDestCity => BadgeType.info,
        DeliveryStatus.inTransit => BadgeType.info,
        DeliveryStatus.delivered => BadgeType.success,
        DeliveryStatus.failedDelivery => BadgeType.error,
        DeliveryStatus.returnedToStore => BadgeType.neutral,
      };

  /// Envío todavía en manos de la plataforma (no terminó).
  bool get isActive => switch (this) {
        DeliveryStatus.delivered || DeliveryStatus.failedDelivery || DeliveryStatus.returnedToStore => false,
        _ => true,
      };

  /// Un repartidor ya lo tiene (el comprador puede necesitar el PIN).
  bool get withRider => switch (this) {
        DeliveryStatus.assigned ||
        DeliveryStatus.pickedUp ||
        DeliveryStatus.atWarehouse ||
        DeliveryStatus.withCarrier ||
        DeliveryStatus.atDestCity ||
        DeliveryStatus.inTransit =>
          true,
        _ => false,
      };
}

extension IntentStatusX on IntentStatus {
  String get label => switch (this) {
        IntentStatus.awaitingPayment => 'Esperando pago',
        IntentStatus.paid => 'Pagado',
        IntentStatus.expired => 'Vencido',
        IntentStatus.cancelled => 'Cancelado',
        IntentStatus.partiallyRefunded => 'Reembolso parcial',
        IntentStatus.refunded => 'Reembolsado',
      };

  BadgeType get badge => switch (this) {
        IntentStatus.awaitingPayment => BadgeType.warning,
        IntentStatus.paid => BadgeType.success,
        IntentStatus.expired => BadgeType.neutral,
        IntentStatus.cancelled => BadgeType.neutral,
        IntentStatus.partiallyRefunded => BadgeType.info,
        IntentStatus.refunded => BadgeType.info,
      };
}

extension PlacementStatusX on PlacementStatus {
  String get label => switch (this) {
        PlacementStatus.awaitingPayment => 'Esperando pago',
        PlacementStatus.scheduled => 'Programado',
        PlacementStatus.active => 'Activo',
        PlacementStatus.expired => 'Terminado',
        PlacementStatus.cancelled => 'Cancelado',
      };

  BadgeType get badge => switch (this) {
        PlacementStatus.awaitingPayment => BadgeType.warning,
        PlacementStatus.scheduled => BadgeType.info,
        PlacementStatus.active => BadgeType.success,
        PlacementStatus.expired => BadgeType.neutral,
        PlacementStatus.cancelled => BadgeType.neutral,
      };
}

extension AppRoleX on AppRole {
  String get label => switch (this) {
        AppRole.buyer => 'Comprar',
        AppRole.seller => 'Mi tienda',
        AppRole.storeManager => 'Encargado',
        AppRole.delivery => 'Repartidor',
        AppRole.admin => 'Administración',
        AppRole.warehouseOperator => 'Depósito',
      };

  /// Rol del backend que habilita este modo.
  String get apiRole => switch (this) {
        AppRole.buyer => 'BUYER',
        AppRole.seller => 'SELLER',
        AppRole.storeManager => 'STORE_MANAGER',
        AppRole.delivery => 'DELIVERY',
        AppRole.admin => 'ADMIN',
        AppRole.warehouseOperator => 'WAREHOUSE_OPERATOR',
      };

  /// Pantalla inicial del modo.
  String get home => switch (this) {
        AppRole.buyer => '/home',
        AppRole.seller => '/home',
        AppRole.storeManager => '/chat',
        AppRole.delivery => '/rider',
        AppRole.admin => '/home',
        AppRole.warehouseOperator => '/warehouse',
      };
}

extension FeaturedTargetX on FeaturedTarget {
  String get label => switch (this) {
        FeaturedTarget.product => 'Producto',
        FeaturedTarget.store => 'Tienda',
      };
}

extension KycStatusX on KycStatus {
  String get label => switch (this) {
        KycStatus.unverified => 'Sin verificar',
        KycStatus.pending => 'En revisión',
        KycStatus.manualReview => 'Revisión manual',
        KycStatus.approved => 'Verificado',
        KycStatus.rejected => 'Rechazado',
      };

  BadgeType get badge => switch (this) {
        KycStatus.unverified => BadgeType.neutral,
        KycStatus.pending => BadgeType.warning,
        KycStatus.manualReview => BadgeType.warning,
        KycStatus.approved => BadgeType.success,
        KycStatus.rejected => BadgeType.error,
      };
}

extension ProductStatusX on ProductStatus {
  String get label => switch (this) {
        ProductStatus.active => 'Activo',
        ProductStatus.paused => 'Pausado',
        ProductStatus.banned => 'Bajado por Jast',
      };

  BadgeType get badge => switch (this) {
        ProductStatus.active => BadgeType.success,
        ProductStatus.paused => BadgeType.warning,
        ProductStatus.banned => BadgeType.error,
      };
}

extension BolivianDepartmentX on BolivianDepartment {
  String get label => switch (this) {
        BolivianDepartment.laPaz => 'La Paz',
        BolivianDepartment.cochabamba => 'Cochabamba',
        BolivianDepartment.santaCruz => 'Santa Cruz',
        BolivianDepartment.oruro => 'Oruro',
        BolivianDepartment.potosi => 'Potosí',
        BolivianDepartment.tarija => 'Tarija',
        BolivianDepartment.chuquisaca => 'Chuquisaca',
        BolivianDepartment.beni => 'Beni',
        BolivianDepartment.pando => 'Pando',
      };
}

extension ChatStageX on ChatStage {
  String get label => switch (this) {
        ChatStage.consultaNueva => 'Consulta nueva',
        ChatStage.porConcretar => 'En negociación',
        ChatStage.ventaConcluida => 'Venta concretada',
        ChatStage.cerradoDisputa => 'Cerrado por disputa',
      };
}

// ── v4 (2026-10-14) ───────────────────────────────────────────────────

extension RiderTypeX on RiderType {
  String get label => switch (this) {
        RiderType.priority => 'Prioritario',
        RiderType.standard => 'Estándar (rutas)',
      };
}

extension EmploymentTypeX on EmploymentType {
  String get label => switch (this) {
        EmploymentType.staff => 'Personal',
        EmploymentType.associate => 'Asociado',
      };
}

extension ShiftTypeX on ShiftType {
  String get label => switch (this) {
        ShiftType.pickup => 'Recojo',
        ShiftType.delivery => 'Entrega',
        ShiftType.priority => 'Motos prioritarias',
      };

  /// El repartidor que puede estar en un turno de este tipo.
  RiderType get riderType => this == ShiftType.priority ? RiderType.priority : RiderType.standard;

  /// Los turnos de recojo y entrega generan rutas; los prioritarios no.
  bool get generatesRuns => this != ShiftType.priority;
}

extension BillingPeriodX on BillingPeriod {
  String get label => switch (this) {
        BillingPeriod.none => 'Solo comisión',
        BillingPeriod.monthly => 'Mensual',
        BillingPeriod.annual => 'Anual',
      };

  /// Sufijo del precio: «/mes», «/año».
  String get suffix => switch (this) {
        BillingPeriod.none => '',
        BillingPeriod.monthly => '/mes',
        BillingPeriod.annual => '/año',
      };
}

extension SellerSubscriptionStatusX on SellerSubscriptionStatus {
  String get label => switch (this) {
        SellerSubscriptionStatus.pendingPayment => 'Pendiente de pago',
        SellerSubscriptionStatus.active => 'Activa',
        SellerSubscriptionStatus.grace => 'En gracia',
        SellerSubscriptionStatus.expired => 'Vencida',
        SellerSubscriptionStatus.cancelled => 'Cancelada',
      };

  BadgeType get badge => switch (this) {
        SellerSubscriptionStatus.pendingPayment => BadgeType.warning,
        SellerSubscriptionStatus.active => BadgeType.success,
        SellerSubscriptionStatus.grace => BadgeType.warning,
        SellerSubscriptionStatus.expired => BadgeType.neutral,
        SellerSubscriptionStatus.cancelled => BadgeType.neutral,
      };
}

extension FeaturedCreditStatusX on FeaturedCreditStatus {
  String get label => switch (this) {
        FeaturedCreditStatus.available => 'Disponible',
        FeaturedCreditStatus.used => 'Usado',
        FeaturedCreditStatus.revoked => 'Revocado',
      };

  BadgeType get badge => switch (this) {
        FeaturedCreditStatus.available => BadgeType.success,
        FeaturedCreditStatus.used => BadgeType.neutral,
        FeaturedCreditStatus.revoked => BadgeType.error,
      };
}

extension IdentityStatusX on IdentityStatus {
  String get label => switch (this) {
        IdentityStatus.pending => 'Faltan fotos',
        IdentityStatus.processing => 'Verificando',
        IdentityStatus.manualReview => 'En revisión',
        IdentityStatus.approved => 'Aprobada',
        IdentityStatus.rejected => 'Rechazada',
      };

  BadgeType get badge => switch (this) {
        IdentityStatus.pending => BadgeType.neutral,
        IdentityStatus.processing => BadgeType.info,
        IdentityStatus.manualReview => BadgeType.warning,
        IdentityStatus.approved => BadgeType.success,
        IdentityStatus.rejected => BadgeType.error,
      };
}

extension IdentityPurposeX on IdentityPurpose {
  String get label => switch (this) {
        IdentityPurpose.seller => 'Tienda',
        IdentityPurpose.rider => 'Repartidor',
      };
}

extension RiderApplicationStatusX on RiderApplicationStatus {
  String get label => switch (this) {
        RiderApplicationStatus.draft => 'Borrador',
        RiderApplicationStatus.submitted => 'Enviada',
        RiderApplicationStatus.needsChanges => 'Requiere cambios',
        RiderApplicationStatus.approved => 'Aprobada',
        RiderApplicationStatus.rejected => 'Rechazada',
      };

  BadgeType get badge => switch (this) {
        RiderApplicationStatus.draft => BadgeType.neutral,
        RiderApplicationStatus.submitted => BadgeType.info,
        RiderApplicationStatus.needsChanges => BadgeType.warning,
        RiderApplicationStatus.approved => BadgeType.success,
        RiderApplicationStatus.rejected => BadgeType.error,
      };
}

extension RunTypeX on RunType {
  String get label => switch (this) {
        RunType.pickup => 'Recojo',
        RunType.delivery => 'Entrega',
        RunType.priority => 'Prioritaria',
      };

  /// «Ruta de recojo», «Ruta de entrega», «Ruta prioritaria».
  String get title => this == RunType.priority ? 'Ruta prioritaria' : 'Ruta de ${label.toLowerCase()}';
}

extension RunStatusX on RunStatus {
  String get label => switch (this) {
        RunStatus.planned => 'Sin repartidor',
        RunStatus.assigned => 'Asignada',
        RunStatus.inProgress => 'En curso',
        RunStatus.completed => 'Terminada',
        RunStatus.cancelled => 'Cancelada',
      };

  BadgeType get badge => switch (this) {
        RunStatus.planned => BadgeType.warning,
        RunStatus.assigned => BadgeType.info,
        RunStatus.inProgress => BadgeType.info,
        RunStatus.completed => BadgeType.success,
        RunStatus.cancelled => BadgeType.neutral,
      };

  bool get isOpen => this == RunStatus.planned || this == RunStatus.assigned || this == RunStatus.inProgress;
}

extension StopTypeX on StopType {
  String get label => switch (this) {
        StopType.storePickup => 'Recojo en tienda',
        StopType.warehouse => 'Depósito',
        StopType.buyerDropoff => 'Entrega',
      };
}

extension StopStatusX on StopStatus {
  String get label => switch (this) {
        StopStatus.pending => 'Pendiente',
        StopStatus.arrived => 'Llegó',
        StopStatus.done => 'Hecha',
        StopStatus.failed => 'Fallida',
        StopStatus.skipped => 'Omitida',
      };

  BadgeType get badge => switch (this) {
        StopStatus.pending => BadgeType.neutral,
        StopStatus.arrived => BadgeType.info,
        StopStatus.done => BadgeType.success,
        StopStatus.failed => BadgeType.error,
        StopStatus.skipped => BadgeType.warning,
      };
}

extension CustodyEventTypeX on CustodyEventType {
  String get label => switch (this) {
        CustodyEventType.storePickup => 'Recogido en la tienda',
        CustodyEventType.warehouseReceived => 'Recibido en el depósito',
        CustodyEventType.loadedForDelivery => 'Salió a reparto',
        CustodyEventType.dispatchedToCarrier => 'Viaja a tu ciudad',
        CustodyEventType.destWarehouseReceived => 'Llegó a tu ciudad',
        CustodyEventType.delivered => 'Entregado',
        CustodyEventType.deliveryFailed => 'Entrega fallida',
        CustodyEventType.returnedToWarehouse => 'Volvió al depósito',
      };
}

extension HandoffMethodX on HandoffMethod {
  String get label => switch (this) {
        HandoffMethod.qr => 'QR',
        HandoffMethod.pin => 'PIN',
        HandoffMethod.manual => 'Manual',
      };
}

extension HandoffActionX on HandoffAction {
  String get label => switch (this) {
        HandoffAction.storePickup => 'Recogido en la tienda',
        HandoffAction.warehouseReceived => 'Recibido en el depósito',
        HandoffAction.loadedForDelivery => 'Cargado para reparto',
        HandoffAction.delivered => 'Entregado al comprador',
      };
}

extension InventoryNextStepX on InventoryNextStep {
  String get label => switch (this) {
        InventoryNextStep.dispatchToCarrier => 'Despachar al transporte',
        InventoryNextStep.deliveryRun => 'Ruta de entrega',
        InventoryNextStep.waitingPackages => 'Esperando paquetes',
      };
}

extension IdentityDocumentKindX on IdentityDocumentKind {
  String get label => switch (this) {
        IdentityDocumentKind.ciFront => 'Carnet (anverso)',
        IdentityDocumentKind.ciBack => 'Carnet (reverso)',
        IdentityDocumentKind.selfie => 'Selfie con el gesto',
      };
}


/// Rol del back (`BUYER`, `WAREHOUSE_OPERATOR`…) en español para el admin.
String apiRoleLabel(String role) => switch (role.toUpperCase()) {
      'BUYER' => 'Comprador',
      'SELLER' => 'Tienda',
      'STORE_MANAGER' => 'Encargado',
      'DELIVERY' => 'Repartidor',
      'WAREHOUSE_OPERATOR' => 'Depósito',
      'SUPPORT' => 'Soporte',
      'ADMIN' => 'Admin',
      _ => role,
    };
