import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/config/app_env.dart';
import '../widgets/rider_shift_card.dart';
import '../widgets/rider_shipment_card.dart';
import '../../../../core/widgets/app_drawer.dart';

/// Mis envíos (`GET /delivery/shipments?status=`): en curso e historial.
/// 05-11-2026: los prioritarios llegan asignados solos (notificación «Nuevo
/// envío prioritario»); se vuelve a pedir cada 30 s mientras está abierta.
class RiderShipmentsScreen extends ConsumerWidget {
  const RiderShipmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(riderDataLoaderProvider); // API: GET /delivery/shipments
    final rider = ref.watch(currentRiderProvider);
    final all = ref.watch(riderShipmentsProvider);
    final active = rider == null ? <Shipment>[] : all.where((s) => riderHasTask(s, rider.id)).toList();
    final history = all.where((s) => !active.contains(s)).toList();

    Widget list(List<Shipment> items, String empty) => items.isEmpty
        ? EmptyState(icon: Icons.local_shipping_outlined, title: empty, message: 'Cuando estés en turno, los envíos prioritarios se te asignan solos y te llega un aviso.')
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, AppSpacing.bottomNavClearance),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, i) => RiderShipmentCard(
              shipment: items[i],
              onTap: () => context.push('/rider/shipment/${items[i].id}'),
            ),
          );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        drawer: const AppDrawer(),
        appBar: AppBar(
          title: const Text('Mis envíos'),
          bottom: TabBar(tabs: [Tab(text: 'En curso (${active.length})'), Tab(text: 'Historial (${history.length})')]),
        ),
        body: PeriodicRefresh(
          every: const Duration(seconds: 30),
          onTick: () {
            if (AppEnv.useApi) ref.invalidate(riderDataLoaderProvider);
          },
          child: TabBarView(
            children: [
              list(active, 'No tienes envíos en curso'),
              list(history, 'Aún no hiciste entregas'),
            ],
          ),
        ),
      ),
    );
  }
}
