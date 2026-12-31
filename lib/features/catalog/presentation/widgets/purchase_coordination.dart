import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/mock/fixtures/store_fixtures.dart';
import '../../../../core/providers/share_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/whatsapp_logo.dart';
import '../../../../core/utils/launchers.dart';
import '../../data/store_repository.dart';
import '../models/catalog_mock_data.dart';
import '../models/catalog_models.dart';

enum PurchaseChannel { chat, whatsapp }

Future<PurchaseChannel?> choosePurchaseChannel(
  BuildContext context, {
  required bool hasWhatsapp,
}) async {
  if (!hasWhatsapp) return PurchaseChannel.chat;
  return showModalBottomSheet<PurchaseChannel>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Cómo quieres coordinar?', style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline),
              title: const Text('Por el chat de Jast'),
              subtitle: const Text('Acuerda la compra con la tienda en Jast.'),
              onTap: () => Navigator.pop(sheetContext, PurchaseChannel.chat),
            ),
            ListTile(
              leading: const WhatsappLogo(),
              title: const Text('Por WhatsApp'),
              subtitle: const Text('Abre WhatsApp para escribirle a la tienda.'),
              onTap: () => Navigator.pop(sheetContext, PurchaseChannel.whatsapp),
            ),
            const Padding(
              padding: EdgeInsets.all(AppSpacing.sm),
              child: Text('Jast no se hace responsable por compras realizadas fuera de la app.'),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> contactStoreOnWhatsapp(
  BuildContext context,
  WidgetRef ref, {
  required String sellerId,
  Product? product,
}) async {
  if (!await requireLogin(context, ref, reason: 'Inicia sesión para escribirle a la tienda.') ||
      !context.mounted) {
    return;
  }
  final auth = ref.read(authProvider);
  if (auth is AuthAuthenticated &&
      ((auth.isSeller && sellerId == CatalogMockData.currentSellerId) ||
       (auth.isStoreManager && sellerId == Session.staffSellerId))) return;
  String? digits;
  try {
    final phone = AppEnv.useMock
        ? CatalogMockData.sellerOf(sellerId)?.hasWhatsapp == true
            ? StoreFixtures.whatsappPhone(sellerId)
            : null
        : await ref.read(storeRepositoryProvider).whatsappPhone(sellerId);
    digits = phone?.replaceAll(RegExp(r'[^0-9]'), '');
  } catch (error) {
    if (error is! AppException || error.statusCode != 404) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No pudimos consultar el WhatsApp de la tienda. Inténtalo de nuevo.')),
        );
      }
      return;
    }
  }
  if (!context.mounted) return;
  if (digits == null || digits.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Esta tienda no muestra su WhatsApp.')),
    );
    return;
  }
  var message = 'Hola, vi tu tienda en Jast.';
  if (product != null) {
    final link = ref.read(shareLinkProvider((productId: product.id, sellerId: null, userId: null)));
    message = 'Hola, vi *${product.title}* en Jast y quiero comprarlo.';
    if (link != null && link.isNotEmpty) message = '$message $link';
  }
  await openWhatsapp(context, Uri.https('wa.me', '/$digits', {'text': message}));
}
