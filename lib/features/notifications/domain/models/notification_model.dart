import '../../../../core/mock/mock_seeds.dart';

/// v4: `delivery` = avisos de recojo, depósito, reparto y llegada (`type: DELIVERY`).
enum NotificationType { logistics, finance, chat, promo, loyalty, security, delivery }

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final String category; // 'Logística & Envío', 'Pago Simple QR', etc.
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String? extraInfo; // e.g. 'Móvil Toyota Hilux'
  final String? buttonText;

  /// Ruta para navegar al tocarla (`link` del backend: `/orders/<id>`,
  /// `/chat/<id>`…).
  final String? link;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.extraInfo,
    this.buttonText,
    this.link,
  });
}

/// Notificaciones semilla (`NotificationEntity` del backend → mapper).
final List<NotificationModel> mockNotifications = MockSeeds.notifications();
