import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_env.dart';
import '../network/api/share_api.dart';
import '../network/dto/dto.dart';

/// `GET /config/share` (público), pedido una vez al iniciar la app y
/// guardado mientras dure. Con `enabled: false` (dominio sin configurar)
/// no se muestra «Compartir». Las plantillas conservan las rutas del backend.
const _shareBaseUrl = 'https://api.buyjastsell.app';

String liveShareUrl(Uri base, String id) =>
    base.resolve('/l/${Uri.encodeComponent(id)}').toString();

String videoShareUrl(ShareConfigDto? config, String id) {
  final encodedId = Uri.encodeComponent(id);
  final base = Uri.parse(_shareBaseUrl);
  final template = config?.videoUrlTemplate;
  if (template != null && template.contains('{videoId}')) {
    final uri = Uri.tryParse(template.replaceAll('{videoId}', encodedId));
    if (uri != null) {
      final resolved = base.resolveUri(uri);
      if ((resolved.scheme == 'https' || resolved.scheme == 'http') &&
          resolved.host.isNotEmpty) {
        return resolved.toString();
      }
    }
  }
  return base.resolve('/v/$encodedId').toString();
}

final shareConfigProvider = FutureProvider<ShareConfigDto?>((ref) async {
  if (AppEnv.useMock) {
    return const ShareConfigDto(
      enabled: true,
      baseUrl: _shareBaseUrl,
      productUrlTemplate: '$_shareBaseUrl/p/{productId}',
      storeUrlTemplate: '$_shareBaseUrl/t/{sellerId}',
      userUrlTemplate: '$_shareBaseUrl/u/{userId}',
      iosAppIds: [],
    );
  }
  try {
    final config = await ref.read(shareApiProvider).config();
    return ShareConfigDto(
      enabled: config.enabled,
      baseUrl: _shareBaseUrl,
      productUrlTemplate: _productionShareTemplate(config.productUrlTemplate),
      storeUrlTemplate: _productionShareTemplate(config.storeUrlTemplate),
      videoUrlTemplate: config.videoUrlTemplate,
      userUrlTemplate: _productionShareTemplate(config.userUrlTemplate),
      androidPackage: config.androidPackage,
      androidStoreUrl: config.androidStoreUrl,
      iosAppIds: config.iosAppIds,
      iosStoreUrl: config.iosStoreUrl,
    );
  } catch (_) {
    return null; // sin configuración: no se muestra el botón
  }
});

String? _productionShareTemplate(String? template) => template?.replaceFirst(
      RegExp(r'^https?://[^/?#]+'),
      _shareBaseUrl,
    );

/// Enlace de un producto, una tienda o un perfil de videos.
final shareLinkProvider = Provider.family<
    String?,
    ({String? productId, String? sellerId, String? userId})>((ref, target) {
  final config = ref.watch(shareConfigProvider).value;
  if (config == null || !config.enabled) return null;
  if (target.productId != null) {
    return config.productUrlTemplate?.replaceAll('{productId}', Uri.encodeComponent(target.productId!));
  }
  if (target.sellerId != null) {
    return config.storeUrlTemplate?.replaceAll('{sellerId}', Uri.encodeComponent(target.sellerId!));
  }
  if (target.userId != null) {
    return config.userUrlTemplate?.replaceAll('{userId}', Uri.encodeComponent(target.userId!));
  }
  return null;
});

/// Copia el enlace y avisa. (Sin paquete de «compartir» nativo: el enlace
/// se pega en WhatsApp, Facebook, etc.)
Future<void> copyShareLink(BuildContext context, String link, {required String what}) async {
  await Clipboard.setData(ClipboardData(text: link));
  if (!context.mounted) return;
  HapticFeedback.lightImpact();
  final subject = what.startsWith('el ') ? 'del ${what.substring(3)}' : 'de $what';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(AppEnv.isDemo ? 'Enlace $subject copiado (demo): $link' : 'Enlace $subject copiado. Pégalo en WhatsApp o donde quieras.'),
    ));
}
