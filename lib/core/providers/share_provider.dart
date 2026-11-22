import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_env.dart';
import '../network/api/share_api.dart';
import '../network/dto/dto.dart';

/// `GET /config/share` (público), pedido una vez al iniciar la app y
/// guardado mientras dure. Con `enabled: false` (dominio sin configurar)
/// no se muestra «Compartir». Las URLs salen de las plantillas: el dominio
/// nunca se escribe a mano en el código.
final shareConfigProvider = FutureProvider<ShareConfigDto?>((ref) async {
  if (AppEnv.useMock) {
    // Demo: plantillas de ejemplo para probar el botón (no es un dominio real).
    return const ShareConfigDto(
      enabled: true,
      baseUrl: 'https://jast.bo',
      productUrlTemplate: 'https://jast.bo/p/{productId}',
      storeUrlTemplate: 'https://jast.bo/t/{sellerId}',
      iosAppIds: [],
    );
  }
  try {
    return await ref.read(shareApiProvider).config();
  } catch (_) {
    return null; // sin configuración: no se muestra el botón
  }
});

/// Enlace para compartir un producto o una tienda, o null si compartir no
/// está habilitado.
final shareLinkProvider = Provider.family<String?, ({String? productId, String? sellerId})>((ref, target) {
  final config = ref.watch(shareConfigProvider).value;
  if (config == null || !config.enabled) return null;
  if (target.productId != null) {
    return config.productUrlTemplate?.replaceAll('{productId}', Uri.encodeComponent(target.productId!));
  }
  if (target.sellerId != null) {
    return config.storeUrlTemplate?.replaceAll('{sellerId}', Uri.encodeComponent(target.sellerId!));
  }
  return null;
});

/// Copia el enlace y avisa. (Sin paquete de «compartir» nativo: el enlace
/// se pega en WhatsApp, Facebook, etc.)
Future<void> copyShareLink(BuildContext context, String link, {required String what}) async {
  await Clipboard.setData(ClipboardData(text: link));
  if (!context.mounted) return;
  HapticFeedback.lightImpact();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(AppEnv.isDemo ? 'Enlace de $what copiado (demo): $link' : 'Enlace de $what copiado. Pégalo en WhatsApp o donde quieras.'),
    ));
}
