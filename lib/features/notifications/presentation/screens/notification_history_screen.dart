import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../domain/models/notification_model.dart';

enum _Filter { all, orders, payments, chat, promos, account }

extension on _Filter {
  String get label => switch (this) {
        _Filter.all => 'Todas',
        _Filter.orders => 'Envíos',
        _Filter.payments => 'Pagos',
        _Filter.chat => 'Chat',
        _Filter.promos => 'Promos',
        _Filter.account => 'Cuenta',
      };

  bool matches(NotificationType type) => switch (this) {
        _Filter.all => true,
        _Filter.orders => type == NotificationType.logistics || type == NotificationType.delivery,
        _Filter.payments => type == NotificationType.finance,
        _Filter.chat => type == NotificationType.chat,
        _Filter.promos => type == NotificationType.promo,
        _Filter.account => type == NotificationType.security || type == NotificationType.loyalty,
      };
}

IconData notificationIcon(NotificationType type) => switch (type) {
      NotificationType.logistics => Icons.local_shipping_outlined,
      NotificationType.finance => Icons.qr_code_2,
      NotificationType.chat => Icons.chat_bubble_outline,
      NotificationType.promo => Icons.local_offer_outlined,
      NotificationType.loyalty => Icons.workspace_premium_outlined,
      NotificationType.security => Icons.shield_outlined,
      NotificationType.delivery => Icons.delivery_dining_outlined,
    };

/// A dónde lleva cada tipo de notificación.
String notificationRoute(NotificationType type) => switch (type) {
      NotificationType.logistics => '/purchases',
      NotificationType.finance => '/purchases',
      NotificationType.chat => '/chat',
      NotificationType.promo => '/home',
      NotificationType.loyalty => '/reviews/my-reviews',
      NotificationType.security => '/auth/kyc',
      NotificationType.delivery => '/purchases',
    };

/// Avisos de cuenta (`SECURITY`) que llegan sin `link`: soporte y
/// disputas → «Mis reclamos»; identidad → verificación; el resto (contraseña,
/// sesión, sanciones) solo se marca como leído.
String? securityRouteFor(NotificationModel n) {
  final text = '${n.title} ${n.body}'.toLowerCase();
  if (RegExp(r'consulta|reclamo|ticket|soporte|disputa|reporte').hasMatch(text)) return '/support/mine';
  if (RegExp(r'identidad|carnet|verificaci|kyc|selfie').hasMatch(text)) return notificationRoute(NotificationType.security);
  return null;
}

/// v4: los `link` del backend que no son rutas de la app se traducen
/// (seguimiento, rutas del repartidor, plan, premios, identidad…).
String appRouteForLink(String link) {
  final path = link.split('?').first;
  final q = link.indexOf('?');
  final query = q < 0 ? '' : link.substring(q);
  final rules = <(RegExp, String Function(Match))>[
    (RegExp(r'^/shipments/([^/]+)(/tracking|/custody)?$'), (m) => '/tracking/${m[1]}'),
    (RegExp(r'^/delivery/runs/([^/]+)$'), (m) => '/rider/runs/${m[1]}'),
    (RegExp(r'^/delivery/runs/?$'), (_) => '/rider/runs'),
    // 05-11-2026: turnos y prioritarios asignados.
    (RegExp(r'^/delivery/shipments/([^/]+)$'), (m) => '/rider/shipment/${m[1]}'),
    (RegExp(r'^/delivery/shipments/?$'), (_) => '/rider/shipments'),
    (RegExp(r'^/delivery/me/shifts'), (_) => '/rider'),
    (RegExp(r'^/admin/delivery/shifts/([^/]+)$'), (m) => '/admin/shifts/${m[1]}'),
    (RegExp(r'^/admin/delivery/shifts/?$'), (_) => '/admin/shifts'),
    // 05-11 noche: «Prioritario sin moto» y «Prioritario sin movimiento».
    // 19-11: «Envíos atrasados» y «Prioritario vencido en cola» llevan
    // `?status=` y `?deliveryType=`: se pasan a la pantalla.
    (RegExp(r'^/admin/delivery/shipments'), (_) => '/admin/shipments$query'),
    // 19-11: «Rutas vencidas cerradas» / «…con paquetes cargados».
    (RegExp(r'^/admin/delivery/runs/([^/]+)$'), (m) => '/admin/runs/${m[1]}'),
    (RegExp(r'^/admin/delivery/runs/?$'), (_) => '/admin/runs$query'),
    // 19-11: «Tu pedido cambió de fecha» (comprador).
    (RegExp(r'^/orders/?$'), (_) => '/purchases'),
    (RegExp(r'^/stores/me/subscription'), (_) => '/subscriptions/mine'),
    (RegExp(r'^/(stores/subscription/)?plans/?$'), (_) => '/subscriptions/plans'),
    (RegExp(r'^/featured/credits'), (_) => '/store/featured-credits'),
    (RegExp(r'^/stores/me/earnings'), (_) => '/store/earnings'),
    (RegExp(r'^/identity'), (_) => '/identity'),
    (RegExp(r'^/warehouse'), (_) => '/warehouse'),
    (RegExp(r'^/admin/identity'), (_) => '/admin/identity'),
    // 15-10-2026: publicación dada de baja (a la tienda), respuesta de
    // soporte y ganancias del repartidor.
    (RegExp(r'^/products/([^/]+)$'), (_) => '/store/products'),
    (RegExp(r'^/support/my-tickets'), (_) => '/support/mine'),
    (RegExp(r'^/delivery/me/earnings'), (_) => '/rider/earnings'),
  ];
  for (final (re, to) in rules) {
    final m = re.firstMatch(path);
    if (m != null) return to(m);
  }
  return link;
}

/// Centro de notificaciones conectado a notificationsProvider.
class NotificationHistoryScreen extends ConsumerStatefulWidget {
  const NotificationHistoryScreen({super.key});

  @override
  ConsumerState<NotificationHistoryScreen> createState() => _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState extends ConsumerState<NotificationHistoryScreen> {
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    // La bandeja se pedía al iniciar sesión y cada 60 s: una notificación
    // nueva («Consulta recibida») no aparecía al abrir la pantalla.
    Future.microtask(() => ref.read(notificationsProvider.notifier).load());
  }

  void _open(NotificationModel n) {
    ref.read(notificationsProvider.notifier).markAsRead(n.id);
    // `link` del backend (`/orders/<id>`, `/chat/<id>`…) o la ruta por tipo.
    // SECURITY sin link no va siempre a la verificación: «Consulta
    // recibida» abría «Verifica tu identidad» (prueba 29-10).
    final fallback = n.type == NotificationType.security ? securityRouteFor(n) : notificationRoute(n.type);
    if (n.link == null && fallback == null) return;
    var route = n.link ?? fallback!;
    // El backend sugiere `/chat/<id>`; en la app la conversación vive en
    // `/chat/conversation/<id>`.
    final chat = RegExp(r'^/chat/(?!conversation/)([^/?]+)$').firstMatch(route);
    if (chat != null) route = '/chat/conversation/${chat.group(1)}';
    route = appRouteForLink(route);
    final uri = Uri.tryParse(route);
    if (uri == null || sellerIdentityRedirect(uri,
        requiredForSeller: ref.read(AppFeatures.sellerIdentityRequired)) != null) return;
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationsProvider);
    final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
    final identityRequired = ref.watch(AppFeatures.sellerIdentityRequired);
    final filters = [
      for (final filter in _Filter.values)
        if ((filter != _Filter.orders || deliveryEnabled) &&
            (filter != _Filter.payments || AppFeatures.paymentsEnabled))
          filter,
    ];
    final items = all.where((n) {
      if (!AppFeatures.paymentsEnabled && n.type == NotificationType.finance) return false;
      final purchase = n.title == 'Compra realizada' &&
          (n.link?.startsWith('/chat/') == true || n.link?.startsWith('/orders/') == true);
      if (!deliveryEnabled &&
          ((n.type == NotificationType.logistics && !purchase) || n.type == NotificationType.delivery)) return false;
      if (n.link != null) {
        final uri = Uri.tryParse(appRouteForLink(n.link!));
        if (uri != null && sellerIdentityRedirect(uri, requiredForSeller: identityRequired) != null) return false;
        final path = uri?.path;
        if (path != null &&
            (featureRedirect(path) != null ||
                deliveryRedirect(path, deliveryEnabled: deliveryEnabled) != null)) {
          return false;
        }
      }
      return _filter.matches(n.type);
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final textTheme = Theme.of(context).textTheme;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final groups = <String, List<NotificationModel>>{};
    for (final n in items) {
      final day = DateTime(n.createdAt.year, n.createdAt.month, n.createdAt.day);
      final key = day == today
          ? 'Hoy'
          : day == today.subtract(const Duration(days: 1))
              ? 'Ayer'
              : 'Anteriores';
      groups.putIfAbsent(key, () => []).add(n);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Más opciones',
            onSelected: (value) {
              final notifier = ref.read(notificationsProvider.notifier);
              if (value == 'read') notifier.markAllAsRead();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'read',
                enabled: unread > 0,
                child: const Text('Marcar todo como leído'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin, vertical: AppSpacing.sm + 2),
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, i) {
                final f = filters[i];
                final selected = f == _filter;
                return ChoiceChip(
                  label: Text(f.label),
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _filter = f);
                  },
                  selectedColor: AppColors.primary,
                  side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
                  labelStyle: textTheme.labelMedium?.copyWith(
                    color: selected ? AppColors.textInverse : AppColors.textSecondary,
                  ),
                );
              },
            ),
          ),
          const Divider(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(notificationsProvider.notifier).load(),
              child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 420,
                        child: EmptyState(
                          icon: Icons.notifications_none,
                          title: 'Estás al día',
                          message: _filter == _Filter.all
                              ? 'Aquí verás ${deliveryEnabled ? 'el avance de tus pedidos, ' : ''}'
                                  '${AppFeatures.paymentsEnabled ? 'pagos y ' : ''}'
                                  'mensajes de Jast y de otros usuarios.'
                              : 'No tienes notificaciones de ${_filter.label.toLowerCase()}.',
                        ),
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                    children: [
                      for (final entry in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.lg, AppSpacing.margin, AppSpacing.sm),
                          child: Text(entry.key, style: textTheme.labelMedium?.copyWith(color: AppColors.textTertiary)),
                        ),
                        for (final n in entry.value)
                          _NotificationTile(notification: n, onTap: () => _open(n)),
                      ],
                    ],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});
  final NotificationModel notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final textTheme = Theme.of(context).textTheme;

    return JotaPressable(
      onTap: onTap,
      scale: 0.98,
      semanticLabel: n.title,
      child: AnimatedContainer(
        duration: AppMotion.base,
        curve: AppMotion.easeOut,
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.margin, vertical: AppSpacing.xs),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: n.isRead ? AppColors.surface : AppColors.primaryLight,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: n.isRead ? AppColors.border : AppColors.primaryContainer),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: n.isRead ? AppColors.surfaceContainerLow : AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                n.category == 'Soporte' ? Icons.support_agent_outlined : notificationIcon(n.type),
                size: 20,
                color: n.isRead ? AppColors.textTertiary : AppColors.primaryDark,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          n.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                        ),
                      ),
                      Text(
                        formatRelative(n.createdAt),
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    n.title,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(shortenUuids(n.body), maxLines: 3, overflow: TextOverflow.ellipsis, style: textTheme.bodyMedium),
                  if (n.extraInfo != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(n.extraInfo!, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                  ],
                  if (n.buttonText != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      n.buttonText!,
                      style: textTheme.labelMedium?.copyWith(color: AppColors.primaryDark),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
