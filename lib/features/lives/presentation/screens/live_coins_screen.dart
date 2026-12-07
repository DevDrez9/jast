import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../application/lives_providers.dart';
import 'live_coin_payment_screen.dart';

class LiveCoinsScreen extends ConsumerStatefulWidget {
  const LiveCoinsScreen({super.key});

  @override
  ConsumerState<LiveCoinsScreen> createState() => _LiveCoinsScreenState();
}

class _LiveCoinsScreenState extends ConsumerState<LiveCoinsScreen> {
  final _packagesKey = GlobalKey();
  int _page = 1;
  bool _purchasing = false;

  Future<void> _purchase(CoinPackageDto package) async {
    if (_purchasing) return;
    _purchasing = true;
    try {
      final result = await Navigator.of(context).push<CoinPaymentResult>(
        MaterialPageRoute(
          builder: (_) => LiveCoinPaymentScreen(package: package),
        ),
      );
      if (!mounted || result == null) return;
      setState(() => _page = 1);
      final messenger = ScaffoldMessenger.of(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '¡Listo! Se acreditaron ${formatCoinCount(result.coins)} monedas.\n'
              'Nuevo saldo: ${formatCoinCount(result.balance)} monedas.',
            ),
          ),
        );
    } finally {
      _purchasing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionScopeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mis monedas')),
      body: session == null
          ? EmptyState(
              title: 'Inicia sesión',
              message:
                  'Ingresa a tu cuenta para ver tu saldo y recargar monedas.',
              icon: Icons.lock_person_outlined,
              actionText: 'Iniciar sesión',
              onAction: () => requireLogin(
                context,
                ref,
                reason: 'Inicia sesión para ver y recargar tus monedas.',
              ),
            )
          : SafeArea(child: _wallet(context)),
    );
  }

  Widget _wallet(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final wallet = ref.watch(coinWalletProvider);
    final coinValue = ref.watch(giftsCatalogProvider).value?.coinValueBs;
    final history = ref.watch(coinHistoryProvider(_page));

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.margin),
      children: [
        wallet.when(
          loading: () => const SkeletonPulse(child: SkeletonBox(height: 112)),
          error: (error, _) => ErrorState.fromError(
            error,
            onRetry: () => ref.read(coinWalletProvider.notifier).load(),
          ),
          data: (wallet) => Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Saldo disponible', style: theme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Icon(
                        Icons.monetization_on,
                        color: AppColors.star,
                        size: 32,
                      ),
                      Text(
                        formatCoinCount(wallet.balance),
                        style: AppTypography.priceHero,
                      ),
                      Text('monedas', style: theme.bodyMedium),
                    ],
                  ),
                  if (coinValue != null && coinValue.isFinite && coinValue > 0)
                    Text(
                      'Valor de referencia: 1 moneda equivale a ${formatBs(coinValue)}',
                      style: theme.bodySmall,
                    ),
                ],
              ),
            ),
          ),
        ),
        if (AppFeatures.paymentsEnabled) ...[
          const SizedBox(height: AppSpacing.xl),
          Text('Recargar monedas', key: _packagesKey, style: theme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          ref.watch(coinPackagesProvider).when(
            loading: () => const SkeletonPulse(
              child: Row(
                children: [
                  Expanded(child: SkeletonBox(height: 112)),
                  SizedBox(width: AppSpacing.gutter),
                  Expanded(child: SkeletonBox(height: 112)),
                ],
              ),
            ),
            error: (error, _) => ErrorState.fromError(
              error,
              onRetry: () => ref.invalidate(coinPackagesProvider),
            ),
            data: (packages) => _packages(context, packages),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text('Historial', style: theme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        history.when(
          loading: () =>
              const Column(children: [ListRowSkeleton(), ListRowSkeleton()]),
          error: (error, _) => ErrorState.fromError(
            error,
            onRetry: () => ref.invalidate(coinHistoryProvider(_page)),
          ),
          data: (history) => _history(history),
        ),
      ],
    );
  }

  Widget _packages(BuildContext context, List<CoinPackageDto> packages) {
    final active = packages.where((package) => package.isActive).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (active.isEmpty) {
      return EmptyState(
        title: 'Sin paquetes disponibles',
        message: 'Vuelve a consultar para ver los paquetes de recarga.',
        icon: Icons.toll_outlined,
        actionText: 'Actualizar paquetes',
        onAction: () => ref.invalidate(coinPackagesProvider),
      );
    }
    final ranked =
        active
            .where((package) => package.price > 0 && package.totalCoins > 0)
            .toList()
          ..sort((a, b) => _ratio(b).compareTo(_ratio(a)));
    final bestId =
        ranked.length > 1 && _ratio(ranked[0]) - _ratio(ranked[1]) > 0.000001
        ? ranked.first.id
        : null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 280 ? 1 : 2;
        final width =
            (constraints.maxWidth - (columns - 1) * AppSpacing.gutter) /
            columns;
        return Wrap(
          spacing: AppSpacing.gutter,
          runSpacing: AppSpacing.gutter,
          children: [
            for (final package in active)
              SizedBox(
                width: width,
                child: JotaPressable(
                  onTap: () => _purchase(package),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (package.id == bestId)
                            Text(
                              'Más elegido',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(color: AppColors.primaryDark),
                            ),
                          Text(
                            '${formatCoinCount(package.coins)} monedas',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (package.bonusCoins > 0)
                            Text(
                              '+${formatCoinCount(package.bonusCoins)} de bono',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            formatBs(package.price),
                            style: AppTypography.price,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  double _ratio(CoinPackageDto package) => package.totalCoins / package.price;

  Widget _history(CoinHistoryDto history) {
    if (history.data.isEmpty && _page == 1) {
      return EmptyState(
        title: 'Aún no hay movimientos',
        message: 'Aquí verás tus recargas, regalos y ajustes.',
        icon: Icons.history,
        actionText: 'Ver paquetes',
        onAction: () {
          final target = _packagesKey.currentContext;
          if (target != null) Scrollable.ensureVisible(target);
        },
      );
    }
    return Column(
      children: [
        for (final item in history.data) ...[
          _CoinMovement(item),
          const Divider(height: 1),
        ],
        if (_page > 1 || history.meta.totalPages > _page)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.center,
            children: [
              IconButton(
                tooltip: 'Página anterior',
                onPressed: _page > 1 ? () => setState(() => _page--) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Text('Página $_page'),
              IconButton(
                tooltip: 'Página siguiente',
                onPressed: history.meta.totalPages > _page
                    ? () => setState(() => _page++)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }
}

class _CoinMovement extends StatelessWidget {
  const _CoinMovement(this.item);

  final CoinHistoryItemDto item;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (item.type) {
      'PURCHASE' => (Icons.add_circle_outline, 'Recarga'),
      'GIFT_SENT' => (
        Icons.card_giftcard_outlined,
        item.gift?.name ?? 'Regalo enviado',
      ),
      _ => (Icons.tune, 'Ajuste de saldo'),
    };
    final amount = item.coins;
    final createdAt = item.createdAt;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: createdAt == null ? null : Text(formatRelative(createdAt)),
      trailing: Text(
        '${amount > 0 ? '+' : ''}${formatCoinCount(amount)}',
        style: AppTypography.priceSm.copyWith(
          color: amount > 0
              ? AppColors.successDark
              : amount < 0
              ? AppColors.errorDark
              : AppColors.textSecondary,
        ),
      ),
    );
  }
}
