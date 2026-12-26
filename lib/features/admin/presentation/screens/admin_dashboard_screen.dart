import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'admin_users_screen.dart';
import 'admin_kyc_screen.dart';
import 'admin_riders_screen.dart';
import 'admin_delivery_rates_screen.dart';
import 'admin_shipments_screen.dart';
import 'admin_payment_reports_screen.dart';
import 'admin_featured_screen.dart';
import 'admin_home_banner_screen.dart';
import 'admin_disputes_screen.dart';
import 'admin_subscriptions_screen.dart';
import 'admin_audit_log_screen.dart';
import 'package:jota_store/core/theme/app_colors.dart';
import 'package:jota_store/core/theme/app_spacing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/api/products_api.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/support_provider.dart';
import '../../../../core/utils/formatters.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // API: GET /support/stats + listas para los contadores.
    final stats = AppEnv.useApi ? ref.watch(supportStatsProvider).value : null;
    if (AppEnv.useApi) {
      ref.watch(adminUsersLoaderProvider);
      ref.watch(supportTicketsLoaderProvider);
      if (ref.watch(AppFeatures.deliveryEnabled)) {
        ref.watch(adminShipmentsLoaderProvider);
        ref.watch(ridersLoadProvider);
      }
    }
    final users = ref.watch(adminUsersProvider);
    final orders = ref.watch(ordersProvider);
    final disputes = AppEnv.useApi
        ? ref.watch(supportTicketsProvider).where((t) => t.isOpen && t.orderId != null).length
        : ref.watch(disputedOrdersProvider).length;
    final kycQueue = ref.watch(kycQueueProvider).length;
    final gmv = orders
        .where((o) => o.wasPaid && o.paymentStatus != PaymentStatus.refunded)
        .fold<double>(0, (s, o) => s + o.totalAmount);
    final escrow = orders
        .where((o) => o.paymentStatus == PaymentStatus.heldInEscrow || o.paymentStatus == PaymentStatus.disputed)
        .fold<double>(0, (s, o) => s + o.totalAmount);
    final reports = ref.watch(paymentReportsProvider).where((t) => t.isOpen).length;
    final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
    final failed = deliveryEnabled ? ref.watch(shipmentsProvider).where((s) => s.status == DeliveryStatus.failedDelivery).length : 0;
    return Scaffold(
      appBar: AppBar(
        // El `titleTextStyle` del tema (texto oscuro) pisaba `foregroundColor`:
        // el título y la flecha casi no se veían sobre el rojo.
        title: const Text('Panel de administración', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textInverse)),
        iconTheme: const IconThemeData(color: AppColors.textInverse),
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.textInverse,
        elevation: 0,
      ),
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Indicadores',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.secondary),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                stats != null
                    ? _buildKpiCard('Usuarios', '${stats.totalUsers}', Icons.people, AppColors.primary)
                    : _buildKpiCard('Usuarios activos', '${users.where((u) => !u.isBanned).length}', Icons.people, AppColors.primary),
                stats != null
                    ? _buildKpiCard('Órdenes', '${stats.totalOrders}', Icons.receipt_long_outlined, AppColors.success)
                    : _buildKpiCard('Ventas', formatBs(gmv), Icons.attach_money, AppColors.success),
                _buildKpiCard('Disputas abiertas', '$disputes', Icons.warning_amber_rounded, AppColors.warning),
                _buildKpiCard('KYC por revisar', '$kycQueue', Icons.verified_user, AppColors.primaryDark),
                _buildKpiCard('En custodia', formatBs(stats?.fundsInEscrow ?? escrow), Icons.lock_outline, AppColors.primary),
                _buildKpiCard('Pagos por verificar', '$reports', Icons.receipt_long, AppColors.warning),
                if (deliveryEnabled) _buildKpiCard('Entregas fallidas', '$failed', Icons.report_gmailerrorred, AppColors.error),
                if (deliveryEnabled) _buildKpiCard('Repartidores activos', '${ref.watch(ridersProvider).where((r) => r.isActive).length}', Icons.two_wheeler, AppColors.primaryDark),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Gestión de la plataforma',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.secondary),
            ),
            const SizedBox(height: 16),
            _buildNavigationCard(
              context,
              'Usuarios diarios',
              Icons.insights_outlined,
              () => context.push('/admin/daily-users'),
            ),
            _buildNavigationCard(context, 'Buscar órdenes (#JST, correo, celular, tienda)', Icons.manage_search, () => context.push('/admin/orders')),
            _buildNavigationCard(context, 'Videos', Icons.video_library_outlined, () => context.push('/admin/videos')),
            if (AppFeatures.livesEnabled)
            _buildNavigationCard(context, 'Lives', Icons.live_tv_outlined, () => context.push('/admin/lives')),
            _buildNavigationCard(context, 'Usuarios y Sanciones', Icons.manage_accounts, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminUsersScreen()))),
            _buildNavigationCard(context, 'Verificación KYC', Icons.verified_user, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminKycScreen()))),
            if (deliveryEnabled) _buildNavigationCard(context, 'Envíos', Icons.local_shipping, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminShipmentsScreen()))),
            if (deliveryEnabled) _buildNavigationCard(context, 'Repartidores', Icons.two_wheeler, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminRidersScreen()))),
            // 05-11-2026: horario por ciudad y zona; el back asigna rutas y prioritarios.
            if (deliveryEnabled) _buildNavigationCard(context, 'Turnos de reparto', Icons.calendar_view_week_outlined, () => context.push('/admin/shifts')),
            if (deliveryEnabled) _buildNavigationCard(context, 'Tarifas de envío', Icons.price_change_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDeliveryRatesScreen()))),
            if (deliveryEnabled) _buildNavigationCard(context, 'Liquidación de repartidores', Icons.request_quote_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDeliveryReportScreen()))),
            if (AppFeatures.paymentsEnabled)
            _buildNavigationCard(context, 'Pagos por verificar (QR vencido)', Icons.receipt_long, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPaymentReportsScreen()))),
            if (AppFeatures.paymentsEnabled)
            _buildNavigationCard(context, 'Destacados', Icons.campaign_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminFeaturedScreen()))),
            _buildNavigationCard(context, 'Resolución de Disputas', Icons.gavel, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminDisputesScreen()))),
            if (AppFeatures.paymentsEnabled)
            _buildNavigationCard(context, 'Planes, suscripciones y premios', Icons.subscriptions, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminSubscriptionsScreen()))),
            // v4: logística por depósito, rutas e identidad.
            if (deliveryEnabled) _buildNavigationCard(context, 'Zonas de reparto', Icons.palette_outlined, () => context.push('/admin/zones')),
            if (deliveryEnabled) _buildNavigationCard(context, 'Depósitos y operadores', Icons.warehouse_outlined, () => context.push('/admin/warehouses')),
            if (deliveryEnabled) _buildNavigationCard(context, 'Rutas de reparto', Icons.route_outlined, () => context.push('/admin/runs')),
            if (deliveryEnabled) _buildNavigationCard(context, 'Mapa en vivo', Icons.map_outlined, () => context.push('/admin/live-map')),
            _buildNavigationCard(context, 'Verificación de identidad', Icons.badge_outlined, () => context.push('/admin/identity')),
            _buildNavigationCard(context, 'Panel de Tickets (Soporte)', Icons.support_agent, () => context.push('/support/admin/tickets')),
            _buildNavigationCard(context, 'Gestión de Categorías', Icons.category, () => context.push('/store/categories')),
            _buildNavigationCard(
              context,
              'Banner del inicio',
              Icons.image_outlined,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminHomeBannerScreen()),
              ),
            ),
            _buildNavigationCard(context, 'Log de Auditoría', Icons.security, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminAuditLogScreen()))),
            // POST /products/reindex: si la búsqueda del catálogo sale vacía
            // o desactualizada (MeiliSearch), vuelve a cargar los productos.
            if (AppEnv.useApi)
              _buildNavigationCard(context, 'Reindexar búsqueda del catálogo', Icons.manage_search, () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  final r = await ref.read(productsApiProvider).reindexAllProducts();
                  messenger.showSnackBar(SnackBar(content: Text(r.message)));
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text(apiErrorText(e))));
                }
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowSm,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.secondary, letterSpacing: -0.02),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(fontSize: 13, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationCard(BuildContext context, String title, IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadowXs,
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 24),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.secondary),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textDisabled),
            ],
          ),
        ),
      ),
    );
  }
}
