import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/constants/delivery_zones.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../widgets/rider_shift_card.dart';
import '../widgets/rider_shipment_card.dart';

/// Inicio del repartidor prioritario (moto), 05-11-2026: ya no hay bolsa de
/// envíos ni «Tomar». Muestra si está en turno (`GET /delivery/me/shifts`) y
/// los envíos que el back le asignó solo (`GET /delivery/shipments`), que se
/// vuelven a pedir cada 30 s y con la notificación «Nuevo envío prioritario».
class RiderHomeScreen extends ConsumerWidget {
  const RiderHomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    bumpV4(ref);
    if (AppEnv.useMock) return Future<void>.delayed(const Duration(milliseconds: 400));
    ref.invalidate(riderDataLoaderProvider);
    await ref.read(riderDataLoaderProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(riderDataLoaderProvider); // API: GET /delivery/shipments
    final rider = ref.watch(currentRiderProvider);
    final active = rider == null ? const <Shipment>[] : ref.watch(riderShipmentsProvider).where((s) => riderHasTask(s, rider.id)).toList();
    final onDuty = ref.watch(myShiftsProvider).value?.onDuty ?? false;
    final textTheme = Theme.of(context).textTheme;
    // Cambiar de repartidor solo existe en el modo demo.
    final testTools = ref.watch(testToolsEnabledProvider) && AppEnv.useMock;

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Mi turno')),
      body: PeriodicRefresh(
        every: const Duration(seconds: 30),
        onTick: () {
          if (AppEnv.useApi) ref.invalidate(riderDataLoaderProvider);
        },
        child: RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, AppSpacing.bottomNavClearance),
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadius.lg)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rider?.name ?? 'Repartidor', style: textTheme.headlineSmall?.copyWith(color: AppColors.textInverse)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      rider == null
                          ? 'Tu perfil de repartidor no está configurado.'
                          : [
                              rider.riderType.label,
                              rider.employmentType.label,
                              DeliveryZones.describeZone(rider.zone),
                              if (!rider.isActive) 'INACTIVO',
                            ].join(' · '),
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
                    ),
                    if (active.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        active.length == 1 ? 'Tienes 1 envío en curso' : 'Tienes ${active.length} envíos en curso',
                        style: textTheme.labelLarge?.copyWith(color: AppColors.primaryContainer),
                      ),
                    ],
                  ],
                ),
              ),
              if (testTools) ...[
                const SizedBox(height: AppSpacing.sm),
                _RiderSwitcher(currentId: rider?.id),
              ],
              const SizedBox(height: AppSpacing.md),
              const RiderShiftCard(),
              const SizedBox(height: AppSpacing.md),
              if (rider != null && !rider.isActive)
                const EmptyState(
                  icon: Icons.block,
                  title: 'Tu cuenta está inactiva',
                  message: 'Un administrador desactivó tu perfil de repartidor: no recibes envíos. Escríbele a soporte.',
                )
              else ...[
                const V4SectionTitle('Envíos asignados'),
                if (active.isEmpty)
                  EmptyState(
                    icon: onDuty ? Icons.notifications_active_outlined : Icons.bedtime_outlined,
                    title: onDuty ? 'Esperando envíos' : 'Sin envíos',
                    message: onDuty
                        ? 'Cuando una tienda de tu zona marque lista una orden prioritaria, se asigna a la moto libre más cercana y te llega un aviso. Mantén la app abierta.'
                        : 'Fuera de turno no recibes envíos prioritarios.',
                  )
                else
                  for (var i = 0; i < active.length; i++) ...[
                    FadeSlideIn(
                      enabled: i < 6,
                      delay: AppMotion.stagger * i,
                      child: RiderShipmentCard(
                        shipment: active[i],
                        onTap: () => context.push('/rider/shipment/${active[i].id}'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Modo pruebas: cambiar de repartidor (y de zona).
class _RiderSwitcher extends ConsumerWidget {
  const _RiderSwitcher({required this.currentId});
  final String? currentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riders = ref.watch(ridersProvider);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        for (final r in riders)
          ChoiceChip(
            label: Text('${r.name.split(' ').first} · ${r.zone}'),
            selected: r.id == currentId,
            onSelected: (_) {
              ref.read(currentRiderIdProvider.notifier).state = r.id;
              bumpV4(ref);
              // El estándar trabaja por rutas.
              if (r.isStandard) context.go('/rider/runs');
            },
          ),
      ],
    );
  }
}
