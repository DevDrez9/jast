import '../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/chat_provider.dart';

const chatPurchaseNotice = AppFeatures.paymentsEnabled
    ? 'Coordina la entrega con la tienda; cuando esté lista te enviará la tarjeta para pagar'
    : 'Acuerda el pago y la entrega directamente con la tienda por este chat.';
const coordinatedSaleNotice = 'Venta coordinada. Acuerden el pago y la entrega directamente.';

/// Abre (o crea) la conversación con un vendedor/comprador y navega a ella.
/// Usar en "Contactar", "Chatear con la tienda", "Escribir al comprador".
/// Con la API crea la sesión con `POST /chat/sessions { productId }`
/// (comprador) o `{ orderId }` (la tienda, desde una venta pagada).
Future<void> openChat(
  BuildContext context,
  WidgetRef ref, {
  required String counterpartId,
  required String counterpartName,
  String? productId,
  String productTitle = '',
  String? orderId,
  String? chatId,
  bool replace = false,
  bool asSeller = false,
}) async {
  final result = chatId != null ? (id: chatId, error: null) : await ref.read(chatSessionsProvider.notifier).open(
        counterpartId: counterpartId,
        counterpartName: counterpartName,
        productId: productId,
        productTitle: productTitle,
        orderId: orderId,
      );
  if (!context.mounted) return;
  final id = result.id;
  if (id == null) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.error ?? 'No se pudo abrir el chat')));
    return;
  }
  final uri = Uri(path: '/chat/conversation/$id', queryParameters: {
    if (orderId != null) 'orderId': orderId,
    if (asSeller) 'as': 'seller',
  });
  if (replace) {
    context.pushReplacement(uri.toString(), extra: counterpartName);
  } else {
    context.push(uri.toString(), extra: counterpartName);
  }
}
