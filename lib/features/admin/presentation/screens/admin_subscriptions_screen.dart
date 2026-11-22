import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';

/// Planes v4 (admin): `GET/POST/PATCH/DELETE /admin/plans`, opciones
/// (`PUT /admin/plans/:id/options`, `DELETE …/options/:optionId`),
/// suscripciones (`GET /admin/subscriptions`), asignar plan
/// (`POST /admin/sellers/:id/plan`), ingresos (`GET /admin/plans/revenue`)
/// y premios de destacado (`GET /admin/featured/credits`).
/// El precio y la comisión se congelan en cada suscripción y cada orden:
/// editar un plan no cambia lo ya cobrado.
class AdminSubscriptionsScreen extends StatelessWidget {
  const AdminSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: _AppBar(),
        body: TabBarView(children: [_PlansTab(), _SubscriptionsTab(), _RevenueTab(), _CreditsTab()]),
      ),
    );
  }
}

class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  const _AppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + kTextTabBarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
        title: const Text('Planes y suscripciones'),
        bottom: const TabBar(
          isScrollable: true,
          tabs: [Tab(text: 'Planes'), Tab(text: 'Suscripciones'), Tab(text: 'Ingresos'), Tab(text: 'Premios')],
        ),
      );
}

// ── Planes ────────────────────────────────────────────────────────────

class _PlansTab extends ConsumerWidget {
  const _PlansTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(adminPlansProvider);
    return V4Async<List<AdminPlanDto>>(
      value: plans,
      builder: (list) {
        final sorted = [...list]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _createPlan(context, ref, sorted),
            icon: const Icon(Icons.add),
            label: const Text('Nuevo plan'),
          ),
          body: RefreshIndicator(
            onRefresh: () async => bumpV4(ref),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 96),
              children: [
                for (final p in sorted) ...[
                  _AdminPlanCard(plan: p, all: sorted),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _createPlan(BuildContext context, WidgetRef ref, List<AdminPlanDto> all) async {
    final body = await showDialog<CreatePlanDto>(context: context, builder: (_) => _CreatePlanDialog(plans: all));
    if (body == null || !context.mounted) return;
    final error = await runV4(ref, (r) => r.adminCreatePlan(body));
    if (context.mounted) v4Snack(context, error, 'Plan ${body.name} creado');
  }
}

class _AdminPlanCard extends ConsumerWidget {
  const _AdminPlanCard({required this.plan, required this.all});
  final AdminPlanDto plan;
  final List<AdminPlanDto> all;

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final body = await showDialog<UpdatePlanDto>(context: context, builder: (_) => _EditPlanDialog(plan: plan, plans: all));
    if (body == null || !context.mounted) return;
    final error = await runV4(ref, (r) => r.adminUpdatePlan(plan.id, body));
    if (context.mounted) v4Snack(context, error, 'Plan ${plan.name} guardado');
  }

  Future<void> _option(BuildContext context, WidgetRef ref, {PlanOptionEntity? option}) async {
    final body = await showDialog<PlanOptionInputDto>(context: context, builder: (_) => _OptionDialog(option: option));
    if (body == null || !context.mounted) return;
    final error = await runV4(ref, (r) => r.adminUpsertPlanOption(plan.id, body));
    if (context.mounted) v4Snack(context, error, 'Opción ${body.billingPeriod.label.toLowerCase()} guardada');
  }

  Future<void> _deactivateOption(BuildContext context, WidgetRef ref, PlanOptionEntity option) async {
    final ok = await v4Confirm(
      context,
      title: 'Desactivar opción ${option.billingPeriod.label.toLowerCase()}',
      message: 'Las tiendas que ya la pagaron la mantienen hasta fin de período; nadie más podrá elegirla.',
      confirm: 'Desactivar',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final error = await runV4(ref, (r) => r.adminDeactivatePlanOption(plan.id, option.id));
    if (context.mounted) v4Snack(context, error, 'Opción desactivada');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await v4Confirm(
      context,
      title: 'Eliminar ${plan.name}',
      message: 'Solo se puede eliminar un plan sin tiendas. Si tiene tiendas, desactívalo.',
      confirm: 'Eliminar',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final error = await runV4(ref, (r) => r.adminDeletePlan(plan.id));
    if (context.mounted) v4Snack(context, error, 'Plan eliminado');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final options = [...plan.options]..sort((a, b) => a.billingPeriod.index.compareTo(b.billingPeriod.index));
    return V4Card(
      color: plan.isActive ? null : AppColors.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('${plan.name}  ·  ${plan.code}', style: text.titleMedium)),
              PopupMenuButton<String>(
                onSelected: (v) => switch (v) {
                  'edit' => _edit(context, ref),
                  'option' => _option(context, ref),
                  _ => _delete(context, ref),
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Editar plan')),
                  PopupMenuItem(value: 'option', child: Text('Agregar opción')),
                  PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (plan.isDefault) const StatusBadge(text: 'Por defecto', type: BadgeType.info),
              StatusBadge(text: plan.isActive ? 'Activo' : 'Inactivo', type: plan.isActive ? BadgeType.success : BadgeType.neutral),
              if (!plan.isPublic) const StatusBadge(text: 'Oculto'),
              StatusBadge(text: '${plan.counts.sellers} tiendas'),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          V4Row('Ventas por período', plan.salesLimitPerPeriod?.toString() ?? 'Ilimitadas'),
          V4Row('Productos activos', plan.activeProductsLimit?.toString() ?? 'Ilimitados'),
          V4Row('Premio destacado', plan.featuredEverySales == null ? 'No' : '${plan.featuredRewardDays} días cada ${plan.featuredEverySales} ventas'),
          V4Row('Reporte de ganancias', plan.hasEarningsReport ? 'Sí' : 'No'),
          if (plan.fallbackPlan != null) V4Row('Al vencer pasa a', plan.fallbackPlan!.name),
          const Divider(height: AppSpacing.lg),
          for (final o in options)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(o.billingPeriod.label, style: TextStyle(color: o.isActive ? null : AppColors.textTertiary)),
              subtitle: Text(
                '${o.billingPeriod == BillingPeriod.none ? 'Sin costo fijo' : '${formatBs(o.price)}${o.billingPeriod.suffix}'} · comisión ${v4Percent(o.commissionPercentage)}'
                '${o.isActive ? '' : ' · inactiva'}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(tooltip: 'Editar', icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _option(context, ref, option: o)),
                  if (o.isActive)
                    IconButton(
                      tooltip: 'Desactivar',
                      icon: const Icon(Icons.block, size: 20, color: AppColors.errorDark),
                      onPressed: () => _deactivateOption(context, ref, o),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

int? _intOrNull(String s) => s.trim().isEmpty ? null : int.tryParse(s.trim());

class _EditPlanDialog extends StatefulWidget {
  const _EditPlanDialog({required this.plan, required this.plans});
  final AdminPlanDto plan;
  final List<AdminPlanDto> plans;

  @override
  State<_EditPlanDialog> createState() => _EditPlanDialogState();
}

class _EditPlanDialogState extends State<_EditPlanDialog> {
  late final _name = TextEditingController(text: widget.plan.name);
  late final _description = TextEditingController(text: widget.plan.description ?? '');
  late final _sales = TextEditingController(text: widget.plan.salesLimitPerPeriod?.toString() ?? '');
  late final _products = TextEditingController(text: widget.plan.activeProductsLimit?.toString() ?? '');
  late final _every = TextEditingController(text: widget.plan.featuredEverySales?.toString() ?? '');
  late final _days = TextEditingController(text: widget.plan.featuredRewardDays.toString());
  late final _order = TextEditingController(text: widget.plan.sortOrder.toString());
  late bool _active = widget.plan.isActive;
  late bool _public = widget.plan.isPublic;
  late bool _default = widget.plan.isDefault;
  late bool _earnings = widget.plan.hasEarningsReport;
  late bool _lives = widget.plan.hasLivesWithoutVerification;
  late String? _fallback = widget.plan.fallbackPlanId;

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return AlertDialog(
      title: Text('Editar ${widget.plan.code}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre')),
            TextField(controller: _description, decoration: const InputDecoration(labelText: 'Descripción'), maxLines: 2),
            TextField(controller: _sales, keyboardType: TextInputType.number, inputFormatters: digits, decoration: const InputDecoration(labelText: 'Ventas por período (vacío = ilimitado)')),
            TextField(controller: _products, keyboardType: TextInputType.number, inputFormatters: digits, decoration: const InputDecoration(labelText: 'Productos activos (vacío = ilimitado)')),
            TextField(controller: _every, keyboardType: TextInputType.number, inputFormatters: digits, decoration: const InputDecoration(labelText: 'Premio cada N ventas (vacío = sin premio)')),
            TextField(controller: _days, keyboardType: TextInputType.number, inputFormatters: digits, decoration: const InputDecoration(labelText: 'Días de cada premio')),
            TextField(controller: _order, keyboardType: TextInputType.number, inputFormatters: digits, decoration: const InputDecoration(labelText: 'Orden')),
            DropdownButtonFormField<String?>(
              initialValue: _fallback,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Plan de respaldo al vencer'),
              items: [
                const DropdownMenuItem(value: null, child: Text('El plan por defecto')),
                for (final p in widget.plans)
                  if (p.id != widget.plan.id) DropdownMenuItem(value: p.id, child: Text(p.name)),
              ],
              onChanged: (v) => setState(() => _fallback = v),
            ),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Activo'), value: _active, onChanged: (v) => setState(() => _active = v)),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Visible para las tiendas'), value: _public, onChanged: (v) => setState(() => _public = v)),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Plan por defecto'), value: _default, onChanged: (v) => setState(() => _default = v)),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Reporte de ganancias'), value: _earnings, onChanged: (v) => setState(() => _earnings = v)),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Lives sin verificación (próximamente)'),
              value: _lives,
              onChanged: (v) => setState(() => _lives = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: () {
            final sales = _intOrNull(_sales.text);
            final products = _intOrNull(_products.text);
            final every = _intOrNull(_every.text);
            Navigator.pop(
              context,
              UpdatePlanDto(
                name: _name.text.trim(),
                description: _description.text.trim(),
                isActive: _active,
                isPublic: _public,
                isDefault: _default,
                salesLimitPerPeriod: sales,
                activeProductsLimit: products,
                fallbackPlanId: _fallback,
                hasEarningsReport: _earnings,
                hasLivesWithoutVerification: _lives,
                featuredEverySales: every,
                featuredRewardDays: _intOrNull(_days.text),
                sortOrder: _intOrNull(_order.text),
                nullFields: {
                  if (sales == null) 'salesLimitPerPeriod',
                  if (products == null) 'activeProductsLimit',
                  if (_fallback == null) 'fallbackPlanId',
                  if (every == null) 'featuredEverySales',
                },
              ),
            );
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _CreatePlanDialog extends StatefulWidget {
  const _CreatePlanDialog({required this.plans});
  final List<AdminPlanDto> plans;

  @override
  State<_CreatePlanDialog> createState() => _CreatePlanDialogState();
}

class _CreatePlanDialogState extends State<_CreatePlanDialog> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _sales = TextEditingController();
  final _products = TextEditingController();
  final _noneCommission = TextEditingController(text: '10');
  final _monthPrice = TextEditingController();
  final _monthCommission = TextEditingController();
  final _yearPrice = TextEditingController();
  final _yearCommission = TextEditingController();
  bool _earnings = false;

  double? _num(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    const decimal = TextInputType.numberWithOptions(decimal: true);
    final codeOk = RegExp(r'^[A-Z0-9_]{2,}$').hasMatch(_code.text.trim());
    return AlertDialog(
      title: const Text('Nuevo plan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Código (A-Z, 0-9, _)'),
              onChanged: (_) => setState(() {}),
            ),
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre'), onChanged: (_) => setState(() {})),
            TextField(controller: _description, decoration: const InputDecoration(labelText: 'Descripción')),
            TextField(controller: _sales, keyboardType: TextInputType.number, inputFormatters: digits, decoration: const InputDecoration(labelText: 'Ventas por período (vacío = ilimitado)')),
            TextField(controller: _products, keyboardType: TextInputType.number, inputFormatters: digits, decoration: const InputDecoration(labelText: 'Productos activos (vacío = ilimitado)')),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Reporte de ganancias'), value: _earnings, onChanged: (v) => setState(() => _earnings = v)),
            const SizedBox(height: AppSpacing.sm),
            Text('Opciones (deja vacías las que no quieras)', style: Theme.of(context).textTheme.labelLarge),
            TextField(controller: _noneCommission, keyboardType: decimal, decoration: const InputDecoration(labelText: 'Solo comisión: % comisión')),
            Row(children: [
              Expanded(child: TextField(controller: _monthPrice, keyboardType: decimal, decoration: const InputDecoration(labelText: 'Mensual Bs'))),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: TextField(controller: _monthCommission, keyboardType: decimal, decoration: const InputDecoration(labelText: '% comisión'))),
            ]),
            Row(children: [
              Expanded(child: TextField(controller: _yearPrice, keyboardType: decimal, decoration: const InputDecoration(labelText: 'Anual Bs'))),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: TextField(controller: _yearCommission, keyboardType: decimal, decoration: const InputDecoration(labelText: '% comisión'))),
            ]),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: !codeOk || _name.text.trim().isEmpty
              ? null
              : () {
                  final options = <PlanOptionInputDto>[
                    if (_num(_noneCommission) != null)
                      PlanOptionInputDto(billingPeriod: BillingPeriod.none, price: 0, commissionPercentage: _num(_noneCommission)!),
                    if (_num(_monthPrice) != null && _num(_monthCommission) != null)
                      PlanOptionInputDto(billingPeriod: BillingPeriod.monthly, price: _num(_monthPrice)!, commissionPercentage: _num(_monthCommission)!),
                    if (_num(_yearPrice) != null && _num(_yearCommission) != null)
                      PlanOptionInputDto(billingPeriod: BillingPeriod.annual, price: _num(_yearPrice)!, commissionPercentage: _num(_yearCommission)!),
                  ];
                  if (options.isEmpty) {
                    v4Snack(context, 'Agrega al menos una opción');
                    return;
                  }
                  Navigator.pop(
                    context,
                    CreatePlanDto(
                      code: _code.text.trim(),
                      name: _name.text.trim(),
                      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
                      isPublic: true,
                      salesLimitPerPeriod: _intOrNull(_sales.text),
                      activeProductsLimit: _intOrNull(_products.text),
                      hasEarningsReport: _earnings,
                      sortOrder: widget.plans.length + 1,
                      options: options,
                    ),
                  );
                },
          child: const Text('Crear'),
        ),
      ],
    );
  }
}

class _OptionDialog extends StatefulWidget {
  const _OptionDialog({this.option});
  final PlanOptionEntity? option;

  @override
  State<_OptionDialog> createState() => _OptionDialogState();
}

class _OptionDialogState extends State<_OptionDialog> {
  late BillingPeriod _period = widget.option?.billingPeriod ?? BillingPeriod.monthly;
  late final _price = TextEditingController(text: widget.option == null ? '' : widget.option!.price.toStringAsFixed(0));
  late final _commission = TextEditingController(text: widget.option?.commissionPercentage.toString() ?? '');

  @override
  Widget build(BuildContext context) {
    const decimal = TextInputType.numberWithOptions(decimal: true);
    final price = _period == BillingPeriod.none ? 0.0 : double.tryParse(_price.text.replaceAll(',', '.'));
    final commission = double.tryParse(_commission.text.replaceAll(',', '.'));
    final valid = price != null && commission != null && commission >= 0 && commission <= 100;
    return AlertDialog(
      title: Text(widget.option == null ? 'Nueva opción' : 'Editar opción'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<BillingPeriod>(
            segments: [for (final p in BillingPeriod.values) ButtonSegment(value: p, label: Text(p.label))],
            selected: {_period},
            onSelectionChanged: widget.option != null ? null : (s) => setState(() => _period = s.first),
          ),
          if (_period != BillingPeriod.none)
            TextField(controller: _price, keyboardType: decimal, decoration: const InputDecoration(labelText: 'Precio (Bs)'), onChanged: (_) => setState(() {})),
          TextField(controller: _commission, keyboardType: decimal, decoration: const InputDecoration(labelText: 'Comisión %'), onChanged: (_) => setState(() {})),
          const SizedBox(height: AppSpacing.sm),
          Text('Las suscripciones vigentes mantienen el precio y la comisión con que se pagaron.', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: !valid ? null : () => Navigator.pop(context, PlanOptionInputDto(billingPeriod: _period, price: price, commissionPercentage: commission)),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

// ── Suscripciones ─────────────────────────────────────────────────────

final _subStatusFilterProvider = StateProvider.autoDispose<SellerSubscriptionStatus?>((ref) => null);

class _SubscriptionsTab extends ConsumerWidget {
  const _SubscriptionsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(_subStatusFilterProvider);
    final page = ref.watch(adminSubscriptionsProvider(status));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _assign(context, ref),
        icon: const Icon(Icons.assignment_ind_outlined),
        label: const Text('Asignar plan'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.sm, AppSpacing.margin, 0),
            child: Row(
              children: [
                ChoiceChip(label: const Text('Todas'), selected: status == null, onSelected: (_) => ref.read(_subStatusFilterProvider.notifier).state = null),
                for (final s in SellerSubscriptionStatus.values) ...[
                  const SizedBox(width: AppSpacing.xs),
                  ChoiceChip(label: Text(s.label), selected: status == s, onSelected: (_) => ref.read(_subStatusFilterProvider.notifier).state = s),
                ],
              ],
            ),
          ),
          Expanded(
            child: V4Async<AdminSubscriptionPageDto>(
              value: page,
              builder: (data) => data.items.isEmpty
                  ? const Center(child: Text('No hay suscripciones con ese filtro'))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, 96),
                      itemCount: data.items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, i) {
                        final s = data.items[i];
                        final store = (s.seller['storeName'] as String?) ?? s.sellerId;
                        return V4Card(
                          onTap: () => _assign(context, ref, sellerId: s.sellerId),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(store, style: Theme.of(context).textTheme.labelLarge)),
                                  StatusBadge(text: s.status.label, type: s.status.badge),
                                ],
                              ),
                              Text(
                                '${s.plan.name} · ${s.billingPeriod.label} · ${formatBs(s.priceSnapshot)} · comisión ${v4Percent(s.commissionSnapshot)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                '${v4Day(s.currentPeriodStart)} → ${v4Day(s.currentPeriodEnd)}'
                                '${s.autoRenew ? ' · renueva sola' : ''}${s.cancelAtPeriodEnd ? ' · cancela al vencer' : ''}'
                                '${s.assignedById != null ? ' · asignada por admin' : ''}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _assign(BuildContext context, WidgetRef ref, {String? sellerId}) async {
    final plans = await ref.read(adminPlansProvider.future);
    if (!context.mounted) return;
    final result = await showDialog<(String, AssignPlanDto)>(
      context: context,
      builder: (_) => _AssignDialog(plans: plans, sellerId: sellerId),
    );
    if (result == null || !context.mounted) return;
    SubscribeResponseDto? response;
    final error = await runV4(ref, (r) async => response = await r.adminAssignPlan(result.$1, result.$2));
    if (context.mounted) v4Snack(context, error, response?.message ?? 'Plan asignado');
  }
}

class _AssignDialog extends ConsumerStatefulWidget {
  const _AssignDialog({required this.plans, this.sellerId});
  final List<AdminPlanDto> plans;
  final String? sellerId;

  @override
  ConsumerState<_AssignDialog> createState() => _AssignDialogState();
}

class _AssignDialogState extends ConsumerState<_AssignDialog> {
  late final _seller = TextEditingController(text: widget.sellerId ?? '');
  final _note = TextEditingController();
  String? _optionId;
  bool _charge = false;

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final p in widget.plans)
        for (final o in p.options)
          if (o.isActive) (p, o),
    ];
    _optionId ??= options.isEmpty ? null : options.first.$2.id;
    // Tiendas: demo, el directorio de ejemplo; API, `GET /admin/users`
    // (`sellerProfile { id, storeName }`).
    if (AppEnv.useApi) ref.watch(adminUsersLoaderProvider);
    final stores = AppEnv.useMock
        ? [for (final e in CatalogMockData.mockSellers.entries) (e.key, e.value.storeName)]
        : [
            for (final u in ref.watch(adminUsersProvider))
              if (u.sellerId != null) (u.sellerId!, '${u.storeName ?? u.name} · ${u.contact}'),
          ];
    return AlertDialog(
      title: const Text('Asignar plan a una tienda'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.sellerId == null && stores.isNotEmpty)
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Tienda'),
                items: [
                  for (final e in stores) DropdownMenuItem(value: e.$1, child: Text(e.$2)),
                ],
                onChanged: (v) => setState(() => _seller.text = v ?? ''),
              )
            else
              TextField(controller: _seller, decoration: const InputDecoration(labelText: 'ID de la tienda (sellerId)'), onChanged: (_) => setState(() {})),
            DropdownButtonFormField<String>(
              initialValue: _optionId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Plan y opción'),
              items: [
                for (final (p, o) in options)
                  DropdownMenuItem(
                    value: o.id,
                    child: Text('${p.name} · ${o.billingPeriod.label}${o.billingPeriod == BillingPeriod.none ? '' : ' · ${formatBs(o.price)}'}'),
                  ),
              ],
              onChanged: (v) => setState(() => _optionId = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Cobrar a la tienda'),
              subtitle: Text(_charge ? 'Se genera el QR y se activa al pagarlo.' : 'Se activa ya, sin cobro (cortesía o pago por fuera).'),
              value: _charge,
              onChanged: (v) => setState(() => _charge = v),
            ),
            TextField(controller: _note, decoration: const InputDecoration(labelText: 'Nota (motivo)')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: _optionId == null || _seller.text.trim().isEmpty
              ? null
              : () => Navigator.pop(
                    context,
                    (
                      _seller.text.trim(),
                      AssignPlanDto(planOptionId: _optionId!, charge: _charge, note: _note.text.trim().isEmpty ? null : _note.text.trim()),
                    ),
                  ),
          child: const Text('Asignar'),
        ),
      ],
    );
  }
}

// ── Ingresos ──────────────────────────────────────────────────────────

class _RevenueTab extends ConsumerWidget {
  const _RevenueTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return V4Async<PlanRevenueDto>(
      value: ref.watch(adminPlansRevenueProvider),
      builder: (data) {
        final text = Theme.of(context).textTheme;
        final max = data.byPlan.fold<double>(0, (m, r) => r.amount > m ? r.amount : m);
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            V4Card(
              color: AppColors.primaryLight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cobrado por planes (90 días)', style: text.bodyMedium),
                  Text(formatBs(data.total, forceDecimals: true), style: text.headlineMedium?.copyWith(color: AppColors.primaryDark)),
                ],
              ),
            ),
            const V4SectionTitle('Por plan'),
            if (data.byPlan.isEmpty) const Text('Sin pagos en el período.'),
            for (final r in data.byPlan)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(r.plan?.name ?? 'Plan eliminado', style: text.labelLarge)),
                      Text('${formatBs(r.amount)} · ${r.payments} pagos', style: text.bodySmall),
                    ]),
                    const SizedBox(height: AppSpacing.xs),
                    LinearProgressIndicator(value: max == 0 ? 0 : r.amount / max, minHeight: 8),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── Premios ───────────────────────────────────────────────────────────

class _CreditsTab extends ConsumerWidget {
  const _CreditsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return V4Async<List<AdminFeaturedCreditDto>>(
      value: ref.watch(adminFeaturedCreditsProvider),
      builder: (list) => list.isEmpty
          ? const Center(child: Text('Todavía no hay premios de destacado'))
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.margin),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) {
                final c = list[i];
                return V4Card(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((c.seller['storeName'] as String?) ?? c.sellerId, style: Theme.of(context).textTheme.labelLarge),
                            Text('${c.days} días · ${c.reason}', style: Theme.of(context).textTheme.bodySmall),
                            Text(
                              'Ganado ${v4Day(c.createdAt)}${c.usedAt != null ? ' · usado ${v4Day(c.usedAt)}' : ''}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(text: c.status.label, type: c.status.badge),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
